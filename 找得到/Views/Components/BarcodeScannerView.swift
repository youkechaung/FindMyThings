import SwiftUI
import AVFoundation

struct BarcodeScannerView: View {
    @Environment(\.dismiss) private var dismiss
    let onScanned: (String) -> Void
    
    var body: some View {
        ZStack {
            ScannerRepresentable { code in
                onScanned(code)
                dismiss()
            }
            .ignoresSafeArea()
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                Spacer()
                Text("对准条码/二维码进行扫描")
                    .foregroundColor(.white)
                    .padding(.bottom, 16)
            }
        }
    }
}

private struct ScannerRepresentable: UIViewControllerRepresentable {
    let onScanned: (String) -> Void
    
    func makeUIViewController(context: Context) -> ScannerViewController {
        let vc = ScannerViewController()
        vc.onScanned = onScanned
        return vc
    }
    
    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {}
}

private final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onScanned: ((String) -> Void)?
    private let captureSession = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var isCompleted = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupCamera()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.layer.bounds
    }
    
    private func setupCamera() {
        guard let videoDevice = AVCaptureDevice.default(for: .video),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              captureSession.canAddInput(videoInput) else { return }
        captureSession.addInput(videoInput)
        
        let metadataOutput = AVCaptureMetadataOutput()
        guard captureSession.canAddOutput(metadataOutput) else { return }
        captureSession.addOutput(metadataOutput)
        metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
        metadataOutput.metadataObjectTypes = supportedTypes()
        
        let previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        self.previewLayer = previewLayer
        
        captureSession.startRunning()
    }
    
    private func supportedTypes() -> [AVMetadataObject.ObjectType] {
        var types: [AVMetadataObject.ObjectType] = [
            .qr, .ean13, .ean8, .code128, .code39, .code93, .upce, .pdf417, .aztec, .itf14, .dataMatrix
        ]
        if #available(iOS 15.4, *) {
            // keep defaults; newer types included above if supported
        }
        return types
    }
    
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !isCompleted else { return }
        for metadata in metadataObjects {
            if let readable = metadata as? AVMetadataMachineReadableCodeObject,
               let stringValue = readable.stringValue,
               supportedTypes().contains(readable.type) {
                isCompleted = true
                captureSession.stopRunning()
                onScanned?(stringValue)
                break
            }
        }
    }
}


