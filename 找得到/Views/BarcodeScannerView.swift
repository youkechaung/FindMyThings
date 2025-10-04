import SwiftUI
import AVFoundation

struct BarcodeScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var scannerDelegate = BarcodeScannerDelegate()
    @State private var isScanning = false
    @State private var errorMessage: String?
    @State private var barcodeResult: BarcodeService.BarcodeResponse.BarcodeData?
    @State private var isProcessing = false
    @State private var barcodeService = BarcodeService()
    
    var onBarcodeScanned: (BarcodeService.BarcodeResponse.BarcodeData) -> Void
    
    var body: some View {
        NavigationView {
            ZStack {
                CameraPreview(session: scannerDelegate.session)
                    .edgesIgnoringSafeArea(.all)
                    
                VStack {
                    HStack {
                        Spacer()
                        Button("关闭") {
                            stopScanning()
                            dismiss()
                        }
                        .padding()
                        .foregroundColor(.white)
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(8)
                        .padding()
                    }
                    
                    Spacer()
                    
                    BarcodeScannerOverlay()
                        .padding(.horizontal, 50)
                    
                    Spacer()
                    
                    Text("请将条码对准扫描框内")
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(8)
                        .padding()
                }
                
                if isProcessing {
                    VStack {
                        Spacer()
                        ProgressView("正在查询条码信息...")
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.black.opacity(0.7))
                            .cornerRadius(12)
                            .padding()
                        Spacer()
                    }
                }
                
                if let errorMessage = errorMessage {
                    VStack {
                        Spacer()
                        Text(errorMessage)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.red.opacity(0.7))
                            .cornerRadius(12)
                            .padding()
                        Button("重试") {
                            self.errorMessage = nil
                            startScanning()
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.blue.opacity(0.7))
                        .cornerRadius(12)
                        .padding()
                        Spacer()
                    }
                }
            }
            .onAppear {
                startScanning()
            }
            .onDisappear {
                stopScanning()
            }
        }
        .navigationBarHidden(true)
    }
    
    private func startScanning() {
        if scannerDelegate.session.isRunning {
            return
        }
        
        scannerDelegate.onBarcodeDetected = { barcode in
            Task {
                await processBarcode(barcode)
            }
        }
        
        do {
            try scannerDelegate.startRunning()
            isScanning = true
        } catch {
            errorMessage = "无法启动相机：\(error.localizedDescription)"
        }
    }
    
    private func stopScanning() {
        scannerDelegate.stopRunning()
        isScanning = false
    }
    
    private func processBarcode(_ barcode: String) async {
        isProcessing = true
        
        do {
            let result = try await barcodeService.queryBarcode(barcode)
            isProcessing = false
            barcodeResult = result
            onBarcodeScanned(result)
            stopScanning()
            dismiss()
        } catch {
            isProcessing = false
            errorMessage = "查询条码失败：\(error.localizedDescription)"
            // 允许用户重试
        }
    }
}

// 相机预览
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.frame = view.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // 视图更新逻辑
    }
}

// 扫描框覆盖层
struct BarcodeScannerOverlay: View {
    var body: some View {
        ZStack {
            // 周围半透明黑色覆盖
            Rectangle()
                .fill(Color.black.opacity(0.5))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(ContentShape(), style: FillStyle(eoFill: true))
                
            // 扫描框
            Rectangle()
                .stroke(Color.white, lineWidth: 2)
                .frame(width: 300, height: 200)
                .overlay(alignment: .topLeading) {
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: 20, height: 20)
                        .offset(x: -1, y: -1)
                }
                .overlay(alignment: .topTrailing) {
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: 20, height: 20)
                        .offset(x: 1, y: -1)
                }
                .overlay(alignment: .bottomLeading) {
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: 20, height: 20)
                        .offset(x: -1, y: 1)
                }
                .overlay(alignment: .bottomTrailing) {
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: 20, height: 20)
                        .offset(x: 1, y: 1)
                }
        }
    }
    
    struct ContentShape: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            
            // 整个屏幕区域
            path.addRect(rect)
            
            // 中间扫描框区域（减去）
            let scanRect = CGRect(
                x: (rect.width - 300) / 2,
                y: (rect.height - 200) / 2,
                width: 300,
                height: 200
            )
            path.addRect(scanRect)
            
            // 在SwiftUI中，我们不在Path上设置填充规则，而是在使用Path时设置
            return path
        }
    }
}

// 条码扫描委托
class BarcodeScannerDelegate: NSObject, AVCaptureMetadataOutputObjectsDelegate, ObservableObject {
    let session = AVCaptureSession()
    var onBarcodeDetected: ((String) -> Void)?
    private var isProcessing = false
    
    override init() {
        super.init()
        setupSession()
    }
    
    private func setupSession() {
        guard let device = AVCaptureDevice.default(for: .video) else {
            print("无法获取相机设备")
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: device)
            session.addInput(input)
            
            let output = AVCaptureMetadataOutput()
            session.addOutput(output)
            
            output.setMetadataObjectsDelegate(self, queue: DispatchQueue.global(qos: .userInteractive))
            output.metadataObjectTypes = [.ean8, .ean13, .upce, .code128, .code39, .code93]
        } catch {
            print("设置相机失败：\(error)")
        }
    }
    
    func startRunning() throws {
        if !session.isRunning {
            session.startRunning()
        }
    }
    
    func stopRunning() {
        if session.isRunning {
            session.stopRunning()
        }
    }
    
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        if isProcessing {
            return
        }
        
        guard let metadataObject = metadataObjects.first as? AVMetadataMachineReadableCodeObject, 
              let barcode = metadataObject.stringValue else {
            return
        }
        
        isProcessing = true
        
        // 延迟处理，避免短时间内重复扫描同一个条码
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.onBarcodeDetected?(barcode)
            self.isProcessing = false
        }
    }
}