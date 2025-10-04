import SwiftUI

struct CategoryCardView: View {
    let categoryGroup: (category: String, items: [Item])
    let isSelected: Bool
    let onTap: (() -> Void)?
    let onBack: (() -> Void)? // Added onBack parameter

    init(categoryGroup: (category: String, items: [Item]), isSelected: Bool, onTap: (() -> Void)? = nil, onBack: (() -> Void)? = nil) {
        self.categoryGroup = categoryGroup
        self.isSelected = isSelected
        self.onTap = onTap
        self.onBack = onBack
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
    
    var body: some View {
        Group {
            if let onTap = onTap {
                Button(action: onTap) {
                    card
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                card
            }
        }
    }

    private var card: some View {
        ZStack(alignment: .topTrailing) {
                VStack(spacing: 8) {
                    Image(systemName: getCategoryIcon(categoryGroup.category))
                        .font(.title)
                        .foregroundColor(.blue)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(Color.blue.opacity(0.1))
                        )
                        .clipShape(Circle())
                    
                    VStack(spacing: 4) {
                        Text(categoryGroup.category)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                        
                        Text("\(categoryGroup.items.count) 件物品")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                
                if isSelected {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Image(systemName: "checkmark")
                                .font(.caption)
                                .foregroundColor(.white)
                        )
                        .offset(x: 8, y: -8)
                }
        }
    }
}
