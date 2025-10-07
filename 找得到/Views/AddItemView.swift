import SwiftUI
import PhotosUI
import Photos
import AVFoundation

struct AddItemView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var itemManager: ItemManager
    @StateObject private var locationManager = LocationManager.shared
    
    @State private var name = ""
    @State private var description = ""
    @State private var category = ""
    @State private var selectedLocation: Location?
    @State private var estimatedPrice = 0.0
    @State private var selectedImage: UIImage?
    @State private var showingImagePicker = false
    @State private var showingCamera = false
    @State private var showingImageSourcePicker = false
    @State private var showingLocationPicker = false
    @State private var isAnalyzing = false
    @State private var inputMethod: InputMethod = .aiRecognition
    @State private var showingCategoryPicker = false
    @State private var newCategory = ""
    @State private var showingAddCategory = false
    @State private var showingBarcodeScanner = false
    @State private var showingCameraPermissionAlert = false
    @State private var cameraPermissionMessage = ""
    @State private var showingMedicineBarcodeScanner = false // 药品条码扫描
    @State private var showingBookBarcodeScanner = false // 图书条码扫描
    
    enum InputMethod {
        case manual
        case aiRecognition
    }
    
    // 计算将要生成的编号
    private var previewItemNumber: String {
        // 获取当前最大编号并加1
        let currentMax = itemManager.items.map { item in
            if let number = Int(item.itemNumber) {
                return number
            }
            return 0
        }.max() ?? 0
        return String(format: "%06d", currentMax + 1)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker("输入方式", selection: $inputMethod) {
                        Text("手动输入").tag(InputMethod.manual)
                        Text("AI识别").tag(InputMethod.aiRecognition)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                // 图片上传部分
                Section {
                    VStack {
                        if let image = selectedImage {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .cornerRadius(10)
                            
                            HStack {
                                Button("更换图片") {
                                    showingImagePicker = true
                                }
                                .foregroundColor(.blue)
                                
                                Spacer()
                                
                                Button("删除图片") {
                                    selectedImage = nil
                                }
                                .foregroundColor(.red)
                            }
                            .padding(.top, 8)
                        } else {
                            HStack(spacing: 16) {
                                Button(action: {
                                    print("点击了相册按钮")
                                    // 检查相册权限
                                    let status = PHPhotoLibrary.authorizationStatus()
                                    print("相册权限状态: \(status.rawValue)")
                                    showingImageSourcePicker = true
                                }) {
                                    VStack {
                                        Image(systemName: "photo")
                                            .font(.title2)
                                            .foregroundColor(.blue)
                                        Text("相册")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue.opacity(0.1))
                                    .cornerRadius(10)
                                }
                                
                                Button(action: {
                                    print("点击了拍照按钮")
                                    // 检查相机权限
                                    let status = AVCaptureDevice.authorizationStatus(for: .video)
                                    print("相机权限状态: \(status.rawValue)")
                                    showingImageSourcePicker = true
                                }) {
                                    VStack {
                                        Image(systemName: "camera")
                                            .font(.title2)
                                            .foregroundColor(.green)
                                        Text("拍照")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.green.opacity(0.1))
                                    .cornerRadius(10)
                                }
                                
                                Button(action: {
                                     print("点击了扫码按钮")
                                    // 检查相机权限
                                    let status = AVCaptureDevice.authorizationStatus(for: .video)
                                    print("扫码相机权限状态: \(status.rawValue)")
                                    showingImageSourcePicker = true
                                }) {
                                    VStack {
                                        Image(systemName: "barcode.viewfinder")
                                            .font(.title2)
                                            .foregroundColor(.purple)
                                        Text("扫码")
                                            .font(.caption)
                                            .foregroundColor(.purple)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.purple.opacity(0.1))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }
                } header: {
                    Text("物品图片")
                }
                
                if isAnalyzing {
                    Section {
                        HStack {
                            Spacer()
                            ProgressView("正在分析物品...")
                            Spacer()
                        }
                    }
                } else {
                    Section {
                        TextField("名称", text: $name)
                            .disabled(isAnalyzing)
                    }
                    
                    Section {
                        TextEditor(text: $description)
                            .frame(minHeight: 100)
                            .disabled(isAnalyzing)
                    } header: {
                        Text("物品描述")
                    }
                    
                    Section {
                        HStack {
                            Text(category.isEmpty ? "选择类别" : category)
                                .foregroundColor(category.isEmpty ? .blue : .primary)
                            Spacer()
                            Button("选择") {
                                showingCategoryPicker = true
                            }
                            .foregroundColor(.blue)
                        }
                    } header: {
                        Text("物品类别")
                    } footer: {
                        if !category.isEmpty {
                            Text("将生成编号：\(previewItemNumber)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Section {
                        HStack {
                            Text("¥")
                            TextField("估算价格", value: $estimatedPrice, format: .number)
                                .keyboardType(.decimalPad)
                                .disabled(isAnalyzing)
                        }
                    } header: {
                        Text("估算价格")
                    }
                }
                
                Section {
                    Button(action: {
                        showingLocationPicker = true
                    }) {
                        HStack {
                            Text(selectedLocation?.fullPath ?? "选择位置")
                                .foregroundColor(selectedLocation == nil ? .blue : .primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.gray)
                        }
                    }
                } header: {
                    Text("存放位置")
                }
            }
            .navigationTitle("添加物品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveItem()
                    }
                    .disabled(name.isEmpty || (inputMethod == .aiRecognition && selectedImage == nil))
                }
            }
            .actionSheet(isPresented: $showingImageSourcePicker) {
                ActionSheet(
                    title: Text("选择图片来源"),
                    buttons: [
                        .default(Text("拍照")) {
                            showingImageSourcePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                showingCamera = true
                            }
                        },
                        .default(Text("从相册选择")) {
                            showingImageSourcePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                showingImagePicker = true
                            }
                        },
                        .default(Text("扫码")) {
                            showingImageSourcePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                showingBarcodeScanner = true
                            }
                        },
                        .default(Text("扫描药品条码")) {
                            showingImageSourcePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                showingMedicineBarcodeScanner = true
                            }
                        },
                        .default(Text("扫描图书条码")) {
                            showingImageSourcePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                showingBookBarcodeScanner = true
                            }
                        },
                        .cancel()
                    ]
                )
            }
            .sheet(isPresented: $showingCamera) {
                CameraView(image: $selectedImage)
                    .onDisappear {
                        print("相机sheet消失，selectedImage: \(selectedImage != nil)")
                        if let image = selectedImage, inputMethod == .aiRecognition {
                            analyzeItem()
                        }
                    }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(image: $selectedImage)
                    .onDisappear {
                        print("相册sheet消失，selectedImage: \(selectedImage != nil)")
                        if let image = selectedImage, inputMethod == .aiRecognition {
                            analyzeItem()
                        }
                    }
            }
            .sheet(isPresented: $showingLocationPicker) {
                LocationPickerView(selectedLocation: $selectedLocation)
            }
            .fullScreenCover(isPresented: $showingBarcodeScanner) {
                BarcodeScannerView { code in
                    // 先显示码值
                    if name.isEmpty { name = code } else { description = (description.isEmpty ? code : "\(description)\n\(code)") }
                    // 查询条码信息并自动填充
                    AIService.shared.lookupBarcode(code) { info in
                        guard let info = info else { return }
                        if info.goodsName.isEmpty == false { name = info.goodsName }
                        if info.trademark.isEmpty == false {
                            // 将品牌拼到描述或名称后
                            if description.isEmpty { description = "品牌：\(info.trademark)" } else { description += "\n品牌：\(info.trademark)" }
                        }
                        if info.spec.isEmpty == false {
                            description += (description.isEmpty ? "规格：\(info.spec)" : "\n规格：\(info.spec)")
                        }
                        if info.goodsType.isEmpty == false {
                            category = info.goodsType.components(separatedBy: ">>").last ?? info.goodsType
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showingMedicineBarcodeScanner) {
                BarcodeScannerView { code in
                    // 查询药品条码信息并自动填充
                    AIService.shared.lookupMedicineBarcode(code) { info in
                        guard let info = info else {
                            // 如果查询失败，至少显示条码值
                            if name.isEmpty { name = code }
                            return
                        }
                        
                        // 设置药品名称
                        if !info.name.isEmpty {
                            name = info.name
                        } else if name.isEmpty {
                            name = code // 如果没有名称，使用条码值
                        }
                        
                        // 如果有商标，添加到名称后面
                        if !info.trademark.isEmpty {
                            name += "（\(info.trademark)）"
                        }
                        
                        // 设置类别为药品
                        category = "药品"
                        
                        // 查找或创建"药箱"位置
                        if let medicineBox = LocationManager.shared.locations.first(where: { $0.name == "药箱" }) {
                            selectedLocation = medicineBox
                        } else {
                            // 如果"药箱"位置不存在，则创建它
                            let medicineBox = LocationManager.shared.addLocation("药箱")
                            selectedLocation = medicineBox
                        }
                        
                        // 构建详细描述
                        var fullDescription = """
药品信息：
规格：\(info.spec)
生产厂家：\(info.manufacturer)
批准文号：\(info.approvalNumber)
有效期：\(info.validity)
贮藏条件：\(info.storage)
用法用量：\(info.usage)
适应症/功能主治：\(info.purpose)
"""
                        
                        // 如果有其他详细信息，添加到描述末尾
                        if !info.description.isEmpty {
                            fullDescription += "\n\n详细说明：\n\(info.description)"
                        }
                        
                        // 去除可能的多余换行
                        fullDescription = fullDescription.trimmingCharacters(in: .whitespacesAndNewlines)
                        description = fullDescription
                        
                        // 将输入方式切换为手动，以便可以保存
                        inputMethod = .manual
                    }
                }
            }
            .fullScreenCover(isPresented: $showingBookBarcodeScanner) {
                BarcodeScannerView { code in
                    // 查询图书条码信息并自动填充
                    AIService.shared.lookupBookByISBN(code) { info in
                        guard let info = info else {
                            // 如果查询失败，至少显示条码值
                            if name.isEmpty { name = code }
                            return
                        }
                        
                        // 设置图书名称
                        if !info.title.isEmpty {
                            name = info.title
                        } else if name.isEmpty {
                            name = code // 如果没有名称，使用条码值
                        }
                        
                        // 设置类别为图书
                        category = "图书"
                        
                        // 查找或创建"书架"位置
                        if let bookshelf = LocationManager.shared.locations.first(where: { $0.name == "书架" }) {
                            selectedLocation = bookshelf
                        } else {
                            // 如果"书架"位置不存在，则创建它
                            let bookshelf = LocationManager.shared.addLocation("书架")
                            selectedLocation = bookshelf
                        }
                        
                        // 构建详细描述
                        var fullDescription = """
图书信息：
书名：\(info.title)
副标题：\(info.subtitle.isEmpty ? "无" : info.subtitle)
作者：\(info.author)
ISBN：\(info.isbn)
出版社：\(info.publisher.isEmpty ? "无" : info.publisher)
出版日期：\(info.pubdate.isEmpty ? "无" : info.pubdate)
页数：\(info.page.isEmpty ? "无" : info.page)
价格：\(info.price.isEmpty ? "无" : info.price)元
"""
                        
                        // 如果有简介，添加到描述中
                        if !info.summary.isEmpty {
                            fullDescription += "\n\n内容简介：\n\(info.summary)"
                        }
                        
                        // 如果有封面URL，添加到描述中
                        if !info.coverUrl.isEmpty {
                            fullDescription += "\n\n封面URL：\(info.coverUrl)"
                        }
                        
                        // 去除可能的多余换行
                        fullDescription = fullDescription.trimmingCharacters(in: .whitespacesAndNewlines)
                        description = fullDescription
                        
                        // 将输入方式切换为手动，以便可以保存
                        inputMethod = .manual
                    }
                }
            }
            .alert("无法使用相机", isPresented: $showingCameraPermissionAlert) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text(cameraPermissionMessage)
            }
            .sheet(isPresented: $showingCategoryPicker) {
                CategoryPickerView(selectedCategory: $category, itemManager: itemManager)
            }
            .alert("添加新类别", isPresented: $showingAddCategory) {
                TextField("类别名称", text: $newCategory)
                Button("取消", role: .cancel) { }
                Button("添加") {
                    if !newCategory.isEmpty {
                        itemManager.addCategory(newCategory)
                        category = newCategory
                        newCategory = ""
                    }
                }
            } message: {
                Text("请输入新的类别名称")
            }
        }
    }
    
    private func analyzeItem() {
        guard let image = selectedImage,
              let imageData = image.jpegData(compressionQuality: 0.8) else {
            return
        }
        
        isAnalyzing = true
        AIService.shared.analyzeItem(imageData: imageData) { itemName, desc, cat, price in
            name = itemName
            description = desc
            category = cat
            estimatedPrice = price
            isAnalyzing = false
        }
    }
    
    private func saveItem() {
        let locationPath = selectedLocation?.fullPath ?? ""
        
        let imageData = selectedImage?.jpegData(compressionQuality: 0.8)
        
        let item = Item(
            name: name,
            location: locationPath,
            description: description,
            category: category,
            estimatedPrice: estimatedPrice,
            imageData: imageData
        )
        
        itemManager.addItem(item)
        dismiss()
    }
}

// MARK: - CategoryPickerView

struct CategoryPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCategory: String
    @ObservedObject var itemManager: ItemManager
    @State private var showingAddCategory = false
    @State private var newCategory = ""
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(itemManager.getAllAvailableCategories(), id: \.self) { category in
                        Button(action: {
                            selectedCategory = category
                            dismiss()
                        }) {
                            HStack {
                                Text(category)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedCategory == category {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                } header: {
                    Text("选择类别")
                }
                
                Section {
                    Button(action: {
                        showingAddCategory = true
                    }) {
                        HStack {
                            Image(systemName: "plus.circle")
                                .foregroundColor(.blue)
                            Text("添加新类别")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .navigationTitle("选择类别")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
            .alert("添加新类别", isPresented: $showingAddCategory) {
                TextField("类别名称", text: $newCategory)
                Button("取消", role: .cancel) { }
                Button("添加") {
                    if !newCategory.isEmpty {
                        itemManager.addCategory(newCategory)
                        selectedCategory = newCategory
                        newCategory = ""
                        dismiss()
                    }
                }
            } message: {
                Text("请输入新的类别名称")
            }
        }
    }
}
