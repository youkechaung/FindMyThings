import SwiftUI

struct CategoryListView: View {
    let items: [Item]
    @EnvironmentObject private var itemManager: ItemManager
    @State private var selectedCategory: String?
    @State private var draggedCategory: String?
    
    // 分享功能相关参数
    @Binding var isSelectingItems: Bool
    @Binding var selectedItems: Set<UUID>
    
    init(items: [Item], isSelectingItems: Binding<Bool>, selectedItems: Binding<Set<UUID>>) {
        self.items = items
        self._isSelectingItems = isSelectingItems
        self._selectedItems = selectedItems
        self._selectedCategory = State(initialValue: nil)
        self._draggedCategory = State(initialValue: nil)
    }
    
    // 网格布局配置
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]
    
    var body: some View {
        Group {
            if let selectedCategory = selectedCategory,
               let categoryGroup = itemManager.getItemsByCategory().first(where: { $0.category == selectedCategory }) {
                AnyView(
                    CategoryItemsView(
                        categoryGroup: categoryGroup,
                        isSelectingItems: $isSelectingItems, // Pass the Binding directly
                        selectedItems: $selectedItems,
                        onBack: {
                            self.selectedCategory = nil
                        }
                    )
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                    .animation(.easeInOut(duration: 0.4), value: selectedCategory)
                )
            } else {
                AnyView(
                    CategoryGridView(
                        isSelectingItems: $isSelectingItems,
                        selectedItems: $selectedItems
                    )
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                    .animation(.easeInOut(duration: 0.4), value: selectedCategory)
                )
            }
        }
    }
}
