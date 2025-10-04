import SwiftUI

struct HomeView: View {
    @Binding var searchText: String
    @ObservedObject var itemManager: ItemManager
    @ObservedObject var authService: AuthService
    @EnvironmentObject private var mysqlService: MySQLService
    @Binding var showingAddItem: Bool
    @Binding var showingImageAnalysis: Bool
    @State private var showingBatchAdd = false
    @State private var showingMultiUpload = false
    
    @State private var selectedItems: Set<UUID> = []
    @State private var isSelectingItems = false
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var isPreparingShare = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                SearchBar(text: $searchText)
                    .padding(.horizontal)
                    .padding(.top)
                    .padding(.bottom, 8)
                
                CategoryListView(
                    items: itemManager.searchItems(query: searchText),
                    isSelectingItems: $isSelectingItems,
                    selectedItems: $selectedItems
                )
            }
            .navigationTitle("物品管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    VoiceButlerButton(itemManager: itemManager)
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if !showingShareSheet && !isPreparingShare {
                        Menu {
                            Button(action: { showingAddItem = true }) {
                                Label("单图上传", systemImage: "square.and.pencil")
                            }
                            Button(action: { showingBatchAdd = true }) {
                                Label("单图多物", systemImage: "camera.on.rectangle")
                            }
                            Button(action: { showingMultiUpload = true }) {
                                Label("多图多物", systemImage: "photo.on.rectangle.angled")
                            }
                            Button(action: { Task { await itemManager.syncFromMySQL() } }) {
                                Label("同步云端", systemImage: "arrow.clockwise")
                            }
                            
                            if !isSelectingItems {
                                Button(action: startItemSelectionForSharing) {
                                    Label("分享物品", systemImage: "square.and.arrow.up")
                                }
                            } else {
                                Button(action: finishItemSelectionAndShare) {
                                    Label("完成并分享", systemImage: "checkmark")
                                }
                                Button(action: cancelItemSelection) {
                                    Label("取消", systemImage: "xmark")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingBatchAdd) {
                BatchAddItemsView()
            }
            .sheet(isPresented: $showingAddItem) {
                AddItemView()
            }
            .sheet(isPresented: $showingMultiUpload) {
                MultiImageUploadView()
            }
            .sheet(isPresented: $showingShareSheet) {
                ActivityViewController(activityItems: shareItems)
            }
        }
        .onAppear {
            Task {
                await itemManager.preloadImages()
            }
        }
    }
    
    private func startItemSelectionForSharing() {
        isSelectingItems = true
        selectedItems.removeAll()
    }
    
    private func finishItemSelectionAndShare() {
        let itemsToShare = itemManager.items.filter { selectedItems.contains($0.id) }
        if itemsToShare.isEmpty {
            isSelectingItems = false
            return
        }
        isPreparingShare = true
        
        Task.detached(priority: .userInitiated) {
            var shareText = "我在「找得到」应用中分享以下物品：\n\n"
            var shareImages: [UIImage] = []
            
            for item in itemsToShare {
                let status = item.isInUse ? "（使用中）" : "（可用）"
                shareText += "• \(item.name) \(status)\n"
                shareText += "  编号: \(item.itemNumber)\n"
                shareText += "  位置: \(item.location)\n"
                shareText += "  价格: ¥\(String(format: "%.2f", item.estimatedPrice))\n"
                shareText += "  分类: \(item.categoryLevel1)\n\n"
                let cacheName = "item_\(item.id.uuidString).jpg"
                if let image = ImageCacheManager.shared.getImage(withName: cacheName) {
                    shareImages.append(image)
                }
            }
            var itemsToShareAny: [Any] = []
            
                // 总是添加文本信息
                itemsToShareAny.append(shareText)
            
                // 如果有图片，也添加图片
                if !shareImages.isEmpty {
                    let limitedImages = Array(shareImages.prefix(9))
                    let processed = limitedImages.compactMap {
                        let downscaled = downscaleImage($0, maxDimension: 2048)
                        return compressImage(downscaled, maxBytes: 3 * 1024 * 1024, jpegQualityFallbacks: [0.7, 0.5, 0.35])
                    }
                    itemsToShareAny.append(contentsOf: processed)
                }
            await MainActor.run {
                self.shareItems = itemsToShareAny
                self.showingShareSheet = true
                self.isSelectingItems = false
                self.isPreparingShare = false
            }
        }
    }
    
    private func loadImageFromURL(_ imageURL: String) -> UIImage? {
        // 如果是 base64 编码的图片
        if let imageData = Data(base64Encoded: imageURL),
           let image = UIImage(data: imageData) {
            return image
        }
        
        // 如果是网络 URL，尝试根据 URL 的文件名从本地缓存加载
        if imageURL.hasPrefix("http"), let url = URL(string: imageURL) {
            let cacheName = url.lastPathComponent
            return ImageCacheManager.shared.getImage(withName: cacheName)
        }
        
        return nil
    }

    // 将图片压缩到不超过 maxBytes，按给定质量等级尝试
    private func compressImage(_ image: UIImage, maxBytes: Int, jpegQualityFallbacks: [CGFloat]) -> UIImage? {
        for quality in jpegQualityFallbacks {
            if let data = image.jpegData(compressionQuality: quality), data.count <= maxBytes {
                return UIImage(data: data)
            }
        }
        // 若仍超限，返回最小质量版本
        if let data = image.jpegData(compressionQuality: jpegQualityFallbacks.last ?? 0.4) {
            return UIImage(data: data)
        }
        return nil
    }
    
    private func downscaleImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxCurrent = max(size.width, size.height)
        guard maxCurrent > maxDimension else { return image }
        let scale = maxDimension / maxCurrent
        let newSize = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    
    private func cancelItemSelection() {
        isSelectingItems = false
        selectedItems.removeAll()
    }
}
