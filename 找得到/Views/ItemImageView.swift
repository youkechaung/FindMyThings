import SwiftUI
import UIKit

// MARK: - 加载器
@MainActor
class ImageLoader: ObservableObject {
    @Published var image: UIImage?
    @Published var isLoading = false
    private var itemID: UUID
    private var imageName: String // Add imageName property
    
    init(itemID: UUID) {
        self.itemID = itemID
        self.imageName = "item_\(itemID.uuidString).jpg" // Initialize imageName
        loadCachedImage()
    }
    
    private func loadCachedImage() {
        if let cachedImage = ImageCacheManager.shared.getImage(withName: imageName) {
            self.image = cachedImage
        }
    }
    
    /// 从URL加载图片
    func loadImage(from url: URL) {
        // 如果已经加载过图片，直接返回
        if image != nil {
            return
        }
        
        // 设置加载状态
        isLoading = true
        
        // 异步加载图片
        Task {
            do {
                // 尝试从缓存中获取图片
                if let cachedImage = ImageCacheManager.shared.getImage(withName: imageName) {
                    await MainActor.run {
                        self.image = cachedImage
                        self.isLoading = false
                    }
                    return
                }
                
                // 从网络加载图片
                let (data, _) = try await URLSession.shared.data(from: url)
                if let loadedImage = UIImage(data: data) {
                    // 缓存加载的图片
                    ImageCacheManager.shared.saveImage(loadedImage, withName: imageName)
                    
                    // 更新UI
                    await MainActor.run {
                        self.image = loadedImage
                        self.isLoading = false
                    }
                }
            } catch {
                print("Error loading image for item \(itemID): \(error.localizedDescription)")
                await MainActor.run {
                    self.isLoading = false
                }
            }
        }
    }
}

// MARK: - 视图
struct ItemImageView: View {
    @StateObject private var imageLoader: ImageLoader
    
    init(itemID: UUID) {
        _imageLoader = StateObject(wrappedValue: ImageLoader(itemID: itemID))
    }
    
    var body: some View {
        Group {
            if let image = imageLoader.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .transition(.opacity.animation(.easeInOut(duration: 0.25)))
            } else {
                // 默认图片（不会频繁闪烁）
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.2))
                    .frame(maxHeight: 300)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                            .font(.largeTitle)
                    )
            }
        }
    }
}

struct ItemImageView_Previews: PreviewProvider {
    static var previews: some View {
        ItemImageView(itemID: UUID())
            .previewLayout(.sizeThatFits)
            .padding()
    }
}
