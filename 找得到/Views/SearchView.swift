import SwiftUI

struct SearchView: View {
    @ObservedObject var itemManager: ItemManager
    @State private var searchText = ""
    @State private var selectedCategory = ""
    
    var filteredItems: [Item] {
        var items = itemManager.items
        
        if !searchText.isEmpty {
            items = items.filter { item in
                item.name.localizedCaseInsensitiveContains(searchText) ||
                item.description.localizedCaseInsensitiveContains(searchText) ||
                item.location.localizedCaseInsensitiveContains(searchText) ||
                item.itemNumber.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        if !selectedCategory.isEmpty {
            items = items.filter { $0.categoryLevel1 == selectedCategory }
        }
        
        return items.sorted { $0.itemNumber < $1.itemNumber }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                SearchBar(text: $searchText)
                    .padding()
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        CategoryFilterButton(
                            title: "全部",
                            isSelected: selectedCategory.isEmpty,
                            action: { selectedCategory = "" }
                        )
                        
                        ForEach(itemManager.getAllAvailableCategories(), id: \.self) { category in
                            CategoryFilterButton(
                                title: category,
                                isSelected: selectedCategory == category,
                                action: { selectedCategory = category }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom)
                
                if filteredItems.isEmpty {
                    EmptyStateView(message: "没有找到相关物品")
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ], spacing: 12) {
                            ForEach(filteredItems) { item in
                                NavigationLink(destination: ItemDetailView(item: item, itemManager: itemManager)) {
                                    ItemCardView(item: item, itemManager: itemManager)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("搜索物品")
        }
    }
}

struct CategoryFilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}
