import SwiftUI

/// 用于显示单个物品信息的卡片视图组件
struct ItemCardView: View {
    /// 物品数据模型
    let item: Item
    /// 物品管理器，用于访问和操作物品数据
    let itemManager: ItemManager
    /// 是否处于选中状态（可选）
    var isSelected: Bool? = nil
    /// 选择回调函数（可选）
    var onSelect: (() -> Void)? = nil
    
    /// 图片加载器，用于加载物品图片
    @StateObject private var imageLoader: ImageLoader
    
    /// 初始化方法
    init(item: Item, itemManager: ItemManager, isSelected: Bool? = nil, onSelect: (() -> Void)? = nil) {
        self.item = item
        self.itemManager = itemManager
        self.isSelected = isSelected
        self.onSelect = onSelect
        // 初始化图片加载器，传入物品ID
        _imageLoader = StateObject(wrappedValue: ImageLoader(itemID: item.id))
    }
    
    /// 主视图内容
    var body: some View {
        // 根据是否有选择回调来决定是否使用Button包裹
        if let onSelect = onSelect {
            Button(action: onSelect) {
                cardContent
            }
        } else {
            cardContent
        }
    }
    
    /// 卡片内容视图（提取为计算属性以避免代码重复）
    private var cardContent: some View {
        ZStack(alignment: .topTrailing) {
            // 卡片主体内容
            VStack(spacing: 8) {
                // 物品图片区域
                if let image = imageLoader.image {
                    // 显示已加载的图片
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        // 如果卡片处于选中状态，添加蓝色边框
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isSelected ?? false ? Color.blue : Color.clear, lineWidth: 3)
                        )
                } else {
                    // 显示占位图
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 120)
                        .overlay(
                            Group {
                                if imageLoader.isLoading {
                                    ProgressView()
                                } else {
                                    Image(systemName: "photo")
                                        .foregroundColor(.gray)
                                        .font(.title2)
                                }
                            }
                        )
                        // 如果卡片处于选中状态，添加蓝色边框
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isSelected ?? false ? Color.blue : Color.clear, lineWidth: 3)
                        )
                }
                
                // 物品信息区域
                VStack(spacing: 4) {
                    // 物品名称
                    Text(item.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.primary)
                    
                    // 物品编号
                    Text(item.itemNumber)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    // 物品位置
                    Text(item.location)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            
            // 选中状态指示器（如果有选择功能）
            if let isSelected = isSelected, isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title)
                    .foregroundColor(.blue)
                    .shadow(radius: 2)
                    .padding(4)
            }
            
            // 物品使用状态指示器
            if item.isInUse {
                VStack {
                    Image(systemName: "hand.raised.fill")
                        .font(.caption)
                        .foregroundColor(.white)
                    Text("使用中")
                        .font(.caption2)
                        .foregroundColor(.white)
                }
                .padding(4)
                .background(Color.orange)
                .cornerRadius(4)
                .offset(x: -4, y: 4)
            }
        }
        .onAppear {
            // 当视图出现时，加载物品图片
            if let imageURLString = item.imageURL,
               imageURLString.lowercased().hasPrefix("http"),
               let imageURL = URL(string: imageURLString) {
                imageLoader.loadImage(from: imageURL)
            } else if let imageURLString = item.imageURL, Data(base64Encoded: imageURLString) != nil {
                // 基于现有逻辑：非 http/https 或 base64 时不加载，避免 Unsupported URL
                // 此处可按需扩展对 base64 的显示（当前视图使用异步网络加载器，跳过）
                print("跳过非 http/https 图片URL 加载")
            }
        }
    }
}

/// ItemCardView的预览提供者
struct ItemCardView_Previews: PreviewProvider {
    static var previews: some View {
        // 创建预览所需的数据
        let supabaseService = SupabaseService()
        let authService = AuthService(supabaseService: supabaseService)
        let itemManager = ItemManager(authService: authService, supabaseService: supabaseService)
        
        // 创建示例物品
        let sampleItem = Item(
            id: UUID(),
            name: "示例手机",
            location: "客厅",
            description: "一部智能手机",
            categoryLevel1: "电子产品",
            estimatedPrice: 5000.0,
            isInUse: true,
            imageURL: nil
        )
        
        // 预览ItemCardView
        return ItemCardView(
            item: sampleItem,
            itemManager: itemManager
        )
        .previewLayout(.fixed(width: 180, height: 240))
        .environmentObject(authService)
    }
}
