import SwiftUI
import UIKit
import MobileCoreServices

struct ItemDetailView: View {
    @State private var editedItem: Item
    @ObservedObject var itemManager: ItemManager
    @StateObject private var locationManager = LocationManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false
    @State private var showingLocationPicker = false
    @State private var selectedLocation: Location?
    @State private var showingCategoryPicker = false
    
    // 图片相关状态
    @State private var showingImagePicker = false
    @State private var imageToCrop: UIImage?
    @State private var imagePickerSourceType: UIImagePickerController.SourceType = .photoLibrary
    
    init(item: Item, itemManager: ItemManager) {
        _editedItem = State(initialValue: item)
        self.itemManager = itemManager
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if isEditing {
                    // 编辑模式下的图片区域 - 可添加/替换/裁剪
                    VStack {
                        if let imageData = editedItem.imageData,
                           let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 300)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            // 没有图片时显示占位符
                            ZStack {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.1))
                                    .frame(height: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                Text("待添加图片")
                                    .foregroundColor(.gray)
                            }
                        }
                        HStack {
                            Menu("更改图片") {
                                Button("从相册选择") {
                                    imagePickerSourceType = .photoLibrary
                                    showingImagePicker = true
                                }
                                Button("拍摄照片") {
                                    imagePickerSourceType = .camera
                                    showingImagePicker = true
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            
                            // if editedItem.imageData != nil {
                            //     Button("裁剪图片") {
                            //         imagePickerSourceType = .photoLibrary
                            //         showingImagePicker = true
                            //     }
                            //     .buttonStyle(.bordered)
                            // }
                        }
                        .padding(.top, 10)
                    }
                } else {
                    // 查看模式下的图片显示
                    if let imageData = editedItem.imageData,
                       let uiImage = UIImage(data: imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 300)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    if isEditing {
                        TextField("名称", text: $editedItem.name)
                            .font(.title)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        
                        HStack {
                            Text("¥")
                            TextField("估算价格", value: $editedItem.estimatedPrice, format: .number)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        Button(action: {
                            showingCategoryPicker = true
                        }) {
                            HStack {
                                Text(editedItem.category.isEmpty ? "选择类别" : editedItem.category)
                                    .foregroundColor(editedItem.category.isEmpty ? .blue : .primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                            }
                        }
                        .buttonStyle(.bordered)
                        
                        Button(action: {
                            showingLocationPicker = true
                        }) {
                            HStack {
                                Text(editedItem.location)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                            }
                        }
                        .buttonStyle(.bordered)
                        
                        TextEditor(text: $editedItem.description)
                            .frame(minHeight: 100)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                    } else {
                        HStack {
                            Text(editedItem.name)
                                .font(.title)
                                .bold()
                            Spacer()
                            if editedItem.estimatedPrice > 0 {
                                Text("¥\(String(format: "%.2f", editedItem.estimatedPrice))")
                                    .font(.title2)
                                    .foregroundColor(.green)
                            }
                        }
                        
                        // 显示物品编号
                        HStack {
                            Text("编号：\(editedItem.itemNumber)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(4)
                            Spacer()
                        }
                        
                        if !editedItem.category.isEmpty {
                            Text(editedItem.category)
                                .font(.subheadline)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(6)
                        }
                        
                        Text("位置：\(editedItem.location)")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        
                        if !editedItem.description.isEmpty {
                            Text("描述")
                                .font(.headline)
                                .padding(.top, 8)
                            Text(editedItem.description)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        if editedItem.isInUse {
                            Text("物品正在使用中")
                                .font(.headline)
                                .foregroundColor(.red)
                                .padding(.top, 8)
                        }
                    }
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if isEditing {
                    Button("完成") {
                        itemManager.updateItem(editedItem)
                        isEditing = false
                    }
                } else {
                    Menu {
                        Button {
                            isEditing = true
                        } label: {
                            Label("编辑", systemImage: "pencil")
                        }
                        
                        Button {
                            itemManager.toggleItemUse(editedItem)
                        } label: {
                            Label(editedItem.isInUse ? "归还" : "使用", 
                                  systemImage: editedItem.isInUse ? "arrow.uturn.backward" : "hand.raised")
                        }
                        
                        Button(role: .destructive) {
                            itemManager.deleteItem(editedItem)
                            dismiss()
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showingLocationPicker) {
            LocationPickerView(selectedLocation: Binding(
                get: { 
                    LocationManager.shared.findLocation(byPath: editedItem.location)
                },
                set: { newLocation in
                    if let location = newLocation {
                        editedItem.location = location.fullPath
                    }
                }
            ))
        }
        .sheet(isPresented: $showingCategoryPicker) {
            CategoryPickerView(selectedCategory: $editedItem.category, itemManager: itemManager)
        }
        .sheet(isPresented: $showingImagePicker) {
            ImagePickerView(
                isPresented: $showingImagePicker,
                sourceType: $imagePickerSourceType,
                onImageSelected: handleImageSelection
            )
        }
    }
}

struct ItemDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ItemDetailView(item: Item(
                name: "示例物品",
                location: "书房",
                description: "这是一个示例物品",
                category: "电子产品",
                estimatedPrice: 100.0,
                imageData: nil
            ), itemManager: ItemManager())
        }
    }
}

// 图片选择器扩展
extension ItemDetailView {
    // 处理图片选择
    func handleImageSelection(image: UIImage?) {
        if let selectedImage = image {
            // 保存裁剪后的图片
            editedItem.imageData = selectedImage.jpegData(compressionQuality: 0.8)
        }
    }
}

// 图片选择器视图
struct ImagePickerView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    @Binding var sourceType: UIImagePickerController.SourceType
    let onImageSelected: (UIImage?) -> Void
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = sourceType
        picker.allowsEditing = true  // 启用编辑模式，提供基本的裁剪功能
        picker.mediaTypes = [kUTTypeImage as String]
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
        uiViewController.sourceType = sourceType
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView
        
        init(_ parent: ImagePickerView) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.onImageSelected(editedImage)
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.onImageSelected(originalImage)
            }
            parent.isPresented = false
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }
    }
}
