import SwiftUI
import UIKit
import PhotosUI

struct BatchImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss: DismissAction
    @Binding var images: [UIImage]  // 绑定一个图片数组，用于存储多选的图片
    let maximumSelectionCount: Int  // 最大可选图片数量
    let onPickCompletion: () -> Void  // 选择完成后的回调
    
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images  // 只显示图片
        configuration.selectionLimit = maximumSelectionCount  // 设置最大选择数量
        
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: BatchImagePicker
        
        init(_ parent: BatchImagePicker) {
            self.parent = parent
        }
        
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()
            
            // 清空之前的选择
            parent.images.removeAll()
            
            // 创建一个dispatch group来处理异步加载图片
            let group = DispatchGroup()
            var loadedImages: [UIImage] = []
            
            for result in results {
                group.enter()
                
                if result.itemProvider.canLoadObject(ofClass: UIImage.self) {
                    result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] (object, error) in
                        defer { group.leave() }
                        
                        if let image = object as? UIImage {
                            loadedImages.append(image)
                        }
                    }
                } else {
                    group.leave()
                }
            }
            
            // 当所有图片加载完成后，更新绑定的数组并调用完成回调
            group.notify(queue: .main) {
                self.parent.images = loadedImages
                self.parent.onPickCompletion()
            }
        }
    }
}