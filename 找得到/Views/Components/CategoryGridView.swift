import SwiftUI

struct CategoryGridView: View {
    @EnvironmentObject private var itemManager: ItemManager
    @Environment(\.dismiss) var dismiss // Add environment dismiss
    @Binding var isSelectingItems: Bool
    @Binding var selectedItems: Set<UUID>
    
    @State private var searchText = ""
    @State private var isGridView = true
    @State private var showingAddItem = false
    @State private var showingImageAnalysis = false
    
    private var filteredCategoryGroups: [(category: String, items: [Item])] {
        let allCategories = itemManager.getAllCategories()
        let groups = allCategories.map { category in
            (category: category, items: itemManager.items.filter {
                isItemInCategory($0, category: category)
            })
        }
        .filter { !$0.items.isEmpty } // 隐藏物品数量为0的类别
        if searchText.isEmpty {
            return groups
        } else {
            return groups.filter { $0.category.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    private func isItemInCategory(_ item: Item, category: String) -> Bool {
        item.categoryLevel1 == category || item.categoryLevel2 == category || item.categoryLevel3 == category
    }
    
    private func isCategorySelected(categoryGroup: (category: String, items: [Item])) -> Bool {
        guard isSelectingItems else { return false }
        return selectedItems.contains(where: { itemID in
            guard let item = itemManager.items.first(where: { $0.id == itemID }) else { return false }
            return isItemInCategory(item, category: categoryGroup.category)
        })
    }
    
    private func handleCategoryCardTap(categoryGroup: (category: String, items: [Item])) {
        if isSelectingItems {
            let itemsInCategory = itemManager.items.filter {
                isItemInCategory($0, category: categoryGroup.category)
            }
            
            let allSelected = itemsInCategory.allSatisfy { selectedItems.contains($0.id) }
            
            if allSelected {
                for item in itemsInCategory {
                    selectedItems.remove(item.id)
                }
            } else {
                for item in itemsInCategory {
                    selectedItems.insert(item.id)
                }
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("分类")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
                
                if isSelectingItems {
                    Button("完成") {
                        isSelectingItems = false
                    }
                        .font(.headline)
                    .foregroundColor(.blue)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    
                    TextField("搜索分类", text: $searchText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                
                Button(action: {
                    isGridView.toggle()
                }) {
                    Image(systemName: isGridView ? "list.bullet" : "square.grid.2x2")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .frame(width: 30, height: 30)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
            
            if isGridView {
                ScrollView {
                LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 16),
                        GridItem(.flexible(), spacing: 16)
                    ], spacing: 16) {
                        ForEach(filteredCategoryGroups, id: \.category) { categoryGroup in
                            if isSelectingItems {
                                // 选择模式：点击进入分类详情页选择单个物品
                                NavigationLink(destination: CategoryItemsView(
                                    categoryGroup: categoryGroup,
                                    isSelectingItems: $isSelectingItems,
                                    selectedItems: $selectedItems,
                                    onBack: { dismiss() }
                                )) {
                                    CategoryCardView(
                                        categoryGroup: categoryGroup,
                                        isSelected: isCategorySelected(categoryGroup: categoryGroup),
                                        onTap: nil
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            else {
                                NavigationLink(destination: CategoryItemsView(
                                    categoryGroup: categoryGroup,
                                    isSelectingItems: $isSelectingItems,
                                    selectedItems: $selectedItems,
                                    onBack: { dismiss() }
                                )) {
                                    CategoryCardView(
                                        categoryGroup: categoryGroup,
                                        isSelected: false,
                                        onTap: nil
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            } else {
                List(filteredCategoryGroups, id: \.category) { categoryGroup in
                    if isSelectingItems {
                        NavigationLink(destination: CategoryItemsView(
                            categoryGroup: categoryGroup,
                            isSelectingItems: $isSelectingItems,
                            selectedItems: $selectedItems,
                            onBack: { dismiss() }
                        )) {
                            HStack {
                                Image(systemName: getCategoryIcon(categoryGroup.category))
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(categoryGroup.category)
                                        .font(.headline)
                                    Text("\(categoryGroup.items.count) 件物品")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if isCategorySelected(categoryGroup: categoryGroup) {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    } else {
                        NavigationLink(destination: CategoryItemsView(
                            categoryGroup: categoryGroup,
                            isSelectingItems: $isSelectingItems,
                            selectedItems: $selectedItems,
                            onBack: { dismiss() }
                        )) {
                            HStack {
                                Image(systemName: getCategoryIcon(categoryGroup.category))
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(categoryGroup.category)
                                        .font(.headline)
                                    Text("\(categoryGroup.items.count) 件物品")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                        }
                    }
                }
                .listStyle(PlainListStyle())
            }
        }
        .background(Color(.systemGroupedBackground))
    }
    
    private func getCategoryIcon(_ category: String) -> String {
        switch category {
        case "电子产品":
            return "laptopcomputer"
        case "衣服":
            return "tshirt"
        case "家具":
            return "bed.double"
        case "书籍":
            return "book"
        case "厨具":
            return "fork.knife"
        case "运动用品":
            return "sportscourt"
        case "化妆品":
            return "paintbrush"
        case "工具":
            return "wrench.and.screwdriver"
        case "玩具":
            return "gamecontroller"
        case "其他":
            return "ellipsis.circle"
        default:
            return "cube.box"
        }
    }
    
    private func isCategoryGroupSelected(categoryGroup: (category: String, items: [Item])) -> Bool {
        selectedItems.contains(where: { itemID in
            guard let item = itemManager.items.first(where: { $0.id == itemID }) else { return false }
            return isItemInCategory(item, category: categoryGroup.category)
        })
    }
}

struct CategoryGridView_Previews: PreviewProvider {
    static var previews: some View {
        // 创建预览所需的数据
        let supabaseService = SupabaseService()
        let authService = AuthService(supabaseService: supabaseService)
        let itemManager = ItemManager(authService: authService, supabaseService: supabaseService)
        
        // 在preview外部定义状态变量
        let isSelectingItems = false
        let selectedItems: Set<UUID> = []
        
        // 使用常量创建预览
        return CategoryGridView(
            isSelectingItems: .constant(isSelectingItems),
            selectedItems: .constant(selectedItems)
        )
        .environmentObject(itemManager) // Inject itemManager into the environment
        .environmentObject(authService)
    }
}
