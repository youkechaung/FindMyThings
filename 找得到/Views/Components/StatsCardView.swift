import SwiftUI

struct StatsCardView: View {
    @ObservedObject var itemManager: ItemManager
    
    var body: some View {
        HStack(spacing: 16) {
            StatItemView(
                icon: "yensign.circle.fill",
                title: "总价值",
                value: "¥\(String(format: "%.0f", itemManager.items.reduce(0) { $0 + $1.estimatedPrice }))",
                color: .green
            )
            
            StatItemView(
                icon: "cube.box.fill",
                title: "物品数量",
                value: "\(itemManager.items.count)件",
                color: .blue
            )
            
            StatItemView(
                icon: "hand.raised.fill",
                title: "使用中",
                value: "\(self.itemManager.getInUseItems().count)件",
                color: .orange
            )
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}
