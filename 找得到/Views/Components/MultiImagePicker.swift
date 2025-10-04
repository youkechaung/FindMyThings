import SwiftUI
import PhotosUI
import UIKit

struct MultiImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    @Binding var images: [UIImage]

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 0 // 0 = unlimited
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: MultiImagePicker

        init(_ parent: MultiImagePicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard !results.isEmpty else {
                parent.dismiss()
                return
            }

            let itemProviders = results.map { $0.itemProvider }
            var loadedImages: [UIImage] = []

            let dispatchGroup = DispatchGroup()

            for provider in itemProviders {
                if provider.canLoadObject(ofClass: UIImage.self) {
                    dispatchGroup.enter()
                    provider.loadObject(ofClass: UIImage.self) { object, _ in
                        defer { dispatchGroup.leave() }
                        if let image = object as? UIImage {
                            loadedImages.append(image)
                        }
                    }
                }
            }

            dispatchGroup.notify(queue: .main) {
                self.parent.images = loadedImages
                self.parent.dismiss()
            }
        }
    }
}


