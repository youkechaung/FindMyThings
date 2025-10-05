import SwiftUI
import PhotosUI

struct BatchAddItemsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var itemManager: ItemManager
    @StateObject private var locationManager = LocationManager.shared
    
    // 添加批量添加模式枚举
    enum BatchMode {
        case singleImageSegmentation // 单张图片分割
        case multipleImagesDirectAdd // 多张图片直接添加
    }
    
    @State private var batchMode: BatchMode = .singleImageSegmentation
    @State private var selectedImage: UIImage?
    @State private var selectedImages: [UIImage] = [] // 存储多选的图片
    @State private var showingImagePicker = false
    @State private var showingCamera = false
    @State private var showingBatchImagePicker = false
    @State private var isAnalyzing = false
    @State private var segmentedItems: [SegmentedItem] = []
    @State private var selectedItems: Set<UUID> = []
    @State private var selectedLocation: Location?
    @State private var showingLocationPicker = false
    @State private var showingSuccessAlert = false
    @State private var addedItemsCount = 0
    @State private var showingEditSheet = false
    @State private var editingItem: SegmentedItem?
    @State private var selectedBatchCategory: String = ""
    @State private var showingBatchCategoryPicker = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // 添加模式选择器
                Picker("批量添加模式", selection: $batchMode) {
                    Text("单张图片分割").tag(BatchMode.singleImageSegmentation)
                    Text("多张图片直接添加").tag(BatchMode.multipleImagesDirectAdd)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                if batchMode == .singleImageSegmentation && selectedImage == nil {
                    // 选择图片界面
                    VStack(spacing: 20) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                        
                        Text("批量添加物品")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("拍照或选择一张包含多个物品的图片\n系统将自动识别并分割每个物品")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        VStack(spacing: 16) {
                            Button(action: {
                                showingImagePicker = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "photo")
                                    Text("从相册选择")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(12)
                            }
                            
                            Button(action: {
                                showingCamera = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "camera")
                                    Text("拍照上传")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green)
                                .cornerRadius(12)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if batchMode == .multipleImagesDirectAdd && selectedImages.isEmpty {
                    // 多张图片选择界面
                    VStack(spacing: 20) {
                        Image(systemName: "photo.fill.on.rectangle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                        
                        Text("批量添加物品")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("选择多张图片，每张图片对应一个物品\n系统将为每张图片创建一个物品")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Button(action: {
                            showingBatchImagePicker = true
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "photo")
                                Text("从相册选择多张图片")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal, 24)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if isAnalyzing {
                    // 分析中界面 - 只在单张图片分割模式下显示
                    VStack(spacing: 20) {
                        ProgressView()
                            .scaleEffect(1.5)
                        
                        Text("正在分析图片...")
                            .font(.headline)
                        
                        Text("系统正在识别和分割图片中的物品，请稍候")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if batchMode == .multipleImagesDirectAdd && !selectedImages.isEmpty {
                    // 多张图片展示界面
                    ScrollView {
                        VStack(spacing: 16) {
                            // 选择的图片网格
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("已选择 \(selectedImages.count) 张图片")
                                        .font(.headline)
                                    
                                    Spacer()
                                    
                                    Button("重新选择") {
                                        selectedImages.removeAll()
                                    }
                                    .foregroundColor(.blue)
                                }
                                .padding(.horizontal)
                                
                                LazyVGrid(columns: [
                                    GridItem(.flexible()),
                                    GridItem(.flexible()),
                                    GridItem(.flexible())
                                ], spacing: 12) {
                                    ForEach(selectedImages.indices, id: \.self) {
                                        index in
                                        Image(uiImage: selectedImages[index])
                                            .resizable()
                                            .scaledToFill()
                                            .frame(height: 120)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .stroke(Color.blue, lineWidth: 2)
                                            )
                                    }
                                }
                                .padding(.horizontal)
                            }
                            
                            // 类别和位置选择
                            VStack(alignment: .leading, spacing: 8) {
                                Text("物品类别")
                                    .font(.headline)
                                    .padding(.horizontal)

                                Button(action: {
                                    showingBatchCategoryPicker = true
                                }) {
                                    HStack {
                                        Text(selectedBatchCategory.isEmpty ? "选择类别" : selectedBatchCategory)
                                            .foregroundColor(selectedBatchCategory.isEmpty ? .blue : .primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .foregroundColor(.gray)
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                }
                                .padding(.horizontal)

                                Divider()

                                Text("存放位置")
                                    .font(.headline)
                                    .padding(.horizontal)
                                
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
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                }
                                .padding(.horizontal)
                            }
                            
                            // 添加按钮
                            Button(action: addMultipleImages) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("添加 \(selectedImages.count) 个物品")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                            .background((selectedLocation == nil || selectedBatchCategory.isEmpty) ? Color.gray : Color.blue)
                            .cornerRadius(12)
                            .disabled(selectedLocation == nil || selectedBatchCategory.isEmpty)
                        }
                        .padding(.horizontal)
                        .padding(.bottom)
                    }
                }
                } else {
                    // 结果展示界面
                    ScrollView {
                        VStack(spacing: 16) {
                            // 原图预览
                            if let image = selectedImage {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("原图")
                                        .font(.headline)
                                        .padding(.horizontal)
                                    
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(maxHeight: 200)
                                        .cornerRadius(12)
                                        .padding(.horizontal)
                                }
                            }
                            
                            // 分割结果
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("识别结果")
                                        .font(.headline)
                                    
                                    Spacer()
                                    
                                    Button("全选") {
                                        selectedItems = Set(segmentedItems.map { $0.id })
                                    }
                                    .foregroundColor(.blue)
                                    
                                    Button("取消全选") {
                                        selectedItems.removeAll()
                                    }
                                    .foregroundColor(.blue)
                                }
                                .padding(.horizontal)
                                
                                LazyVGrid(columns: [
                                    GridItem(.flexible()),
                                    GridItem(.flexible())
                                ], spacing: 12) {
                                                                    ForEach(segmentedItems) { item in
                                    SegmentedItemCard(
                                        item: item,
                                        isSelected: selectedItems.contains(item.id),
                                        onToggle: { isSelected in
                                            if isSelected {
                                                selectedItems.insert(item.id)
                                            } else {
                                                selectedItems.remove(item.id)
                                            }
                                        },
                                        onEdit: { item in
                                            editingItem = item
                                            showingEditSheet = true
                                        }
                                    )
                                }
                                }
                                .padding(.horizontal)
                            }
                            
                            // 位置选择
                            VStack(alignment: .leading, spacing: 8) {
                                Text("存放位置")
                                    .font(.headline)
                                    .padding(.horizontal)
                                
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
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                }
                                .padding(.horizontal)
                            }
                            
                            // 添加按钮
                            Button(action: addSelectedItems) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("添加选中物品 (\(selectedItems.count)个)")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(selectedItems.isEmpty || selectedLocation == nil ? Color.gray : Color.blue)
                                .cornerRadius(12)
                            }
                            .disabled(selectedItems.isEmpty || selectedLocation == nil)
                            .padding(.horizontal)
                            .padding(.bottom)
                        }
                    }
                }
            }
            .navigationTitle("批量添加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if selectedImage != nil && !isAnalyzing {
                        Menu {
                            Button(action: {
                                showingImagePicker = true
                            }) {
                                Label("从相册选择", systemImage: "photo")
                            }
                            Button(action: {
                                showingCamera = true
                            }) {
                                Label("拍照", systemImage: "camera")
                            }
                            Button(action: {
                                selectedImage = nil
                                segmentedItems = []
                                selectedItems.removeAll()
                            }) {
                                Label("清除", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .onAppear {
                if selectedBatchCategory.isEmpty {
                    selectedBatchCategory = UserDefaults.standard.string(forKey: "LastBatchCategory") ?? ""
                }
                if selectedLocation == nil {
                    if let path = UserDefaults.standard.string(forKey: "LastBatchLocation"),
                       let restored = LocationManager.shared.findLocation(byPath: path) {
                        selectedLocation = restored
                    }
                }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(image: $selectedImage)
                    .onDisappear {
                        if let image = selectedImage {
                            analyzeImage(image)
                        }
                    }
            }
            // 添加BatchImagePicker的调用
            .sheet(isPresented: $showingBatchImagePicker) {
                BatchImagePicker(
                    images: $selectedImages,
                    maximumSelectionCount: 50, // 限制最多选择50张图片
                    onPickCompletion: {}
                )
            }
            .sheet(isPresented: $showingCamera) {
                CameraView(image: $selectedImage)
                    .onDisappear {
                        if let image = selectedImage {
                            analyzeImage(image)
                        }
                    }
            }
            .sheet(isPresented: $showingLocationPicker) {
                LocationPickerView(selectedLocation: $selectedLocation)
            }
            .sheet(isPresented: $showingBatchCategoryPicker) {
                CategoryPickerView(
                    selectedCategory: $selectedBatchCategory,
                    itemManager: itemManager
                )
            }
            .alert("添加成功", isPresented: $showingSuccessAlert) {
                Button("确定") {
                    dismiss()
                }
            } message: {
                Text("成功添加了 \(addedItemsCount) 个物品到系统中")
            }
            .sheet(isPresented: $showingEditSheet) {
                if let item = editingItem {
                    SegmentedItemEditView(
                        item: item,
                        itemManager: itemManager,
                        onSave: { updatedItem in
                            if let index = segmentedItems.firstIndex(where: { $0.id == updatedItem.id }) {
                                segmentedItems[index] = updatedItem
                            }
                        }
                    )
                }
            }
        }
    }
    
    // MARK: - 分析图片并分割物品
    private func analyzeImage(_ image: UIImage) {
        isAnalyzing = true
        
        AIService.shared.segmentAndAnalyzeImage(image) { items in
            DispatchQueue.main.async {
                // 为每个分割的物品生成正确的编号
                var updatedItems: [SegmentedItem] = []
                for (index, item) in items.enumerated() {
                    let newItemNumber = self.itemManager.generateItemNumber()
                    let updatedItem = SegmentedItem(
                        id: item.id,
                        image: item.image,
                        name: item.name,
                        description: item.description,
                        category: item.category,
                        estimatedPrice: item.estimatedPrice,
                        confidence: item.confidence,
                        itemNumber: newItemNumber
                    )
                    updatedItems.append(updatedItem)
                }
                
                self.segmentedItems = updatedItems
                self.isAnalyzing = false
                
                // 默认选中所有物品
                self.selectedItems = Set(updatedItems.map { $0.id })
            }
        }
    }
    
    // MARK: - 批量添加多张图片对应的物品
    private func addMultipleImages() {
        guard let location = selectedLocation?.fullPath else { return }
        let category = selectedBatchCategory
        if !category.isEmpty {
            UserDefaults.standard.set(category, forKey: "LastBatchCategory")
        }
        if let locationPath = selectedLocation?.fullPath {
            UserDefaults.standard.set(locationPath, forKey: "LastBatchLocation")
        }
        
        var addedCount = 0
        
        for image in selectedImages {
            let imageData = image.jpegData(compressionQuality: 0.8)
            let itemNumber = itemManager.generateItemNumber()
            
            // 创建物品时使用图片名称的默认值
            let newItem = Item(
                itemNumber: itemNumber,
                name: "未命名物品", // 初始名称，用户可以后续编辑
                location: location,
                description: "",
                category: category.isEmpty ? "其他" : category,
                estimatedPrice: 0,
                imageData: imageData
            )
            
            itemManager.addItem(newItem)
            addedCount += 1
        }
        
        addedItemsCount = addedCount
        showingSuccessAlert = true
    }
    
    private func addSelectedItems() {
        guard let location = selectedLocation?.fullPath else { return }
        
        var addedCount = 0
        
        for item in segmentedItems {
            if selectedItems.contains(item.id) {
                let imageData = item.image.jpegData(compressionQuality: 0.8)
                
                let newItem = Item(
                    itemNumber: item.itemNumber,
                    name: item.name,
                    location: location,
                    description: item.description,
                    category: item.category,
                    estimatedPrice: item.estimatedPrice,
                    imageData: imageData
                )
                
                itemManager.addItem(newItem)
                addedCount += 1
            }
        }
        
        addedItemsCount = addedCount
        showingSuccessAlert = true
    }
}

// MARK: - SegmentedItemCard

struct SegmentedItemCard: View {
    let item: SegmentedItem
    let isSelected: Bool
    let onToggle: (Bool) -> Void
    let onEdit: (SegmentedItem) -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            // 选择按钮
            HStack {
                Spacer()
                Button(action: {
                    onToggle(!isSelected)
                }) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundColor(isSelected ? .blue : .gray)
                }
            }
            
            // 物品图片
            Image(uiImage: item.image)
                .resizable()
                .scaledToFill()
                .frame(height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 3)
                )
            
            // 物品信息
            VStack(spacing: 4) {
                Text(item.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                
                Text(item.itemNumber)
                    .font(.caption2)
                    .foregroundColor(.gray)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(4)
                
                Text(item.category)
                    .font(.caption)
                    .foregroundColor(.blue)
                
                if item.estimatedPrice > 0 {
                    Text("¥\(String(format: "%.0f", item.estimatedPrice))")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
            
            // 编辑按钮
            Button(action: {
                onEdit(item)
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "pencil")
                    Text("编辑")
                }
                .font(.caption)
                .foregroundColor(.blue)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(6)
            }
        }
        .padding(8)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

// MARK: - SegmentedItemEditView

struct SegmentedItemEditView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var itemManager: ItemManager
    let item: SegmentedItem
    let onSave: (SegmentedItem) -> Void
    
    @State private var editedName: String
    @State private var editedCategory: String
    @State private var editedDescription: String
    @State private var editedPrice: String
    @State private var editedItemNumber: String
    @State private var showingCategoryPicker = false
    
    init(item: SegmentedItem, itemManager: ItemManager, onSave: @escaping (SegmentedItem) -> Void) {
        self.item = item
        self.itemManager = itemManager
        self.onSave = onSave
        self._editedName = State(initialValue: item.name)
        self._editedCategory = State(initialValue: item.category)
        self._editedDescription = State(initialValue: item.description)
        self._editedPrice = State(initialValue: String(format: "%.0f", item.estimatedPrice))
        self._editedItemNumber = State(initialValue: item.itemNumber)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // 物品图片
                    Image(uiImage: item.image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .cornerRadius(12)
                    
                    VStack(spacing: 16) {
                        // 物品编号
                        VStack(alignment: .leading, spacing: 8) {
                            Text("物品编号")
                                .font(.headline)
                            TextField("输入物品编号", text: $editedItemNumber)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        // 物品名称
                        VStack(alignment: .leading, spacing: 8) {
                            Text("物品名称")
                                .font(.headline)
                            TextField("输入物品名称", text: $editedName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        // 分类
                        VStack(alignment: .leading, spacing: 8) {
                            Text("分类")
                                .font(.headline)
                            Button(action: {
                                showingCategoryPicker = true
                            }) {
                                HStack {
                                    Text(editedCategory.isEmpty ? "选择分类" : editedCategory)
                                        .foregroundColor(editedCategory.isEmpty ? .blue : .primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.gray)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                            }
                        }
                        
                        // 描述
                        VStack(alignment: .leading, spacing: 8) {
                            Text("描述")
                                .font(.headline)
                            TextField("输入物品描述", text: $editedDescription)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        // 预估价格
                        VStack(alignment: .leading, spacing: 8) {
                            Text("预估价格")
                                .font(.headline)
                            TextField("输入预估价格", text: $editedPrice)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.numberPad)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("编辑物品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveChanges()
                    }
                    .disabled(editedName.isEmpty)
                }
            }
            .sheet(isPresented: $showingCategoryPicker) {
                CategoryPickerView(
                    selectedCategory: $editedCategory,
                    itemManager: itemManager
                )
            }
        }
    }
    
    private func saveChanges() {
        let updatedItem = SegmentedItem(
            id: item.id,
            image: item.image,
            name: editedName,
            description: editedDescription,
            category: editedCategory,
            estimatedPrice: Double(editedPrice) ?? 0,
            confidence: item.confidence,
            itemNumber: editedItemNumber
        )
        onSave(updatedItem)
        dismiss()
    }
}
