import SwiftUI

/// 用于显示特定分类下物品列表的视图组件
struct CategoryItemsView: View {
    /// 分类组信息，包含分类名称和该分类下的物品
    let categoryGroup: (category: String, items: [Item])
    /// 物品管理器，用于访问和操作物品数据
    @EnvironmentObject var itemManager: ItemManager
    /// 是否处于物品选择模式
    @Binding var isSelectingItems: Bool
    /// 已选择物品的ID集合（绑定）
    @Binding var selectedItems: Set<UUID>
    /// 返回按钮的回调函数
    let onBack: () -> Void
    
    /// 主视图内容
    var body: some View {
        VStack(spacing: 0) {
            // 顶部导航栏
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.blue)
                }
                Text(categoryGroup.category)
                    .font(.title)
                    .fontWeight(.bold)
                Spacer()
            }
            .padding()
            
            // 物品列表
            if categoryGroup.items.isEmpty {
                // 空状态视图
                EmptyStateView(message: "该分类下暂无物品")
            } else {
                // 物品网格
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ], spacing: 12) {
                        ForEach(categoryGroup.items) {
                            item in
                            if isSelectingItems {
                                // 选择模式：点击选择/取消选择
                                ItemCardView(
                                    item: item,
                                    itemManager: itemManager,
                                    isSelected: selectedItems.contains(item.id),
                                    onSelect: {
                                        if selectedItems.contains(item.id) {
                                            selectedItems.remove(item.id)
                                        } else {
                                            selectedItems.insert(item.id)
                                        }
                                    }
                                )
                            } else {
                                // 非选择模式：点击进入详情
                                NavigationLink(destination: ItemDetailView(item: item, itemManager: itemManager)) {
                                    ItemCardView(
                                        item: item,
                                        itemManager: itemManager
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    .padding()
                }
            }
        }
    }
}

/// 另一个初始化方法，仅接受分类名称、选择状态和回调函数
struct CategoryItemsView_Picker: View {
    /// 分类名称
    let category: String
    /// 是否处于物品选择模式（绑定）
    @Binding var isSelectingItems: Bool
    /// 已选择物品的ID集合（绑定）
    @Binding var selectedItems: Set<UUID>
    /// 环境中的物品管理器
    @EnvironmentObject private var itemManager: ItemManager
    
    var body: some View {
        // 构建一个假的CategoryItemsView，只用于选择
        VStack {
            Text("选择\(category)分类下的物品")
                .font(.title)
                .padding()
            
            Button("返回") {
                isSelectingItems = false
            }
            .foregroundColor(.blue)
        }
    }
}

/// CategoryItemsView的预览提供者
struct CategoryItemsView_Previews: PreviewProvider {
    static var previews: some View {
        // 创建预览所需的数据
        let supabaseService = SupabaseService()
        let authService = AuthService(supabaseService: supabaseService)
        let itemManager = ItemManager(authService: authService, supabaseService: supabaseService)
        
        // 添加一些示例物品
        let sampleItems = [
            Item(
                id: UUID(),
                name: "示例手机",
                location: "客厅",
                description: "一部智能手机",
                categoryLevel1: "电子产品",
                estimatedPrice: 5000.0,
                imageURL: nil
            ),
            Item(
                id: UUID(),
                name: "示例笔记本",
                location: "书房",
                description: "一台笔记本电脑",
                categoryLevel1: "电子产品",
                estimatedPrice: 8000.0,
                imageURL: nil
            )
        ]
        
        let categoryGroup = (category: "电子产品", items: sampleItems)
        @State var selectedItems: Set<UUID> = []
        
        // 预览CategoryItemsView
        return CategoryItemsView(
            categoryGroup: categoryGroup,
            isSelectingItems: .constant(false),
            selectedItems: $selectedItems,
            onBack: {}
        )
        .environmentObject(authService)
        .environmentObject(itemManager) // Add itemManager to environment
    }
}