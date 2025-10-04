import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var itemManager: ItemManager
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    OverviewStatsView(itemManager: itemManager)
                    
                    CategoryStatsView(itemManager: itemManager)
                    
                    ValueStatsView(itemManager: itemManager)
                    
                    UsageStatsView(itemManager: itemManager)
                }
                .padding()
            }
            .navigationTitle("统计分析")
        }
    }
}

struct OverviewStatsView: View {
    @ObservedObject var itemManager: ItemManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("总览")
                .font(.headline)
                .padding(.horizontal)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                StatCardView(
                    title: "物品总数",
                    value: "\(itemManager.items.count)",
                    icon: "cube.box.fill",
                    color: .blue
                )
                
                StatCardView(
                    title: "总价值",
                    value: "¥\(String(format: "%.0f", itemManager.getTotalValue()))",
                    icon: "yensign.circle.fill",
                    color: .green
                )
                
                StatCardView(
                    title: "使用中",
                    value: "\(self.itemManager.getInUseItems().count)",
                    icon: "hand.raised.fill",
                    color: .orange
                )
                
                StatCardView(
                    title: "分类数",
                    value: "\(itemManager.getUsedCategoriesCount())",
                    icon: "folder.fill",
                    color: .purple
                )
            }
            .padding(.horizontal)
        }
    }
}

struct CategoryStatsView: View {
    @ObservedObject var itemManager: ItemManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("分类统计")
                .font(.headline)
                .padding(.horizontal)
            
            VStack(spacing: 12) {
                ForEach(itemManager.getCategoryItemCounts(), id: \.category) { stat in
                    HStack {
                        Text(stat.category)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Text("\(stat.count)件")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.blue)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal)
        }
    }
}

struct ValueStatsView: View {
    @ObservedObject var itemManager: ItemManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("价值分布")
                .font(.headline)
                .padding(.horizontal)
            
            VStack(spacing: 12) {
                ForEach(itemManager.getTotalValueByCategory(), id: \.category) { stat in
                    HStack {
                        Text(stat.category)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Text("¥\(String(format: "%.0f", stat.value))")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal)
        }
    }
}

struct UsageStatsView: View {
    @ObservedObject var itemManager: ItemManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("使用情况")
                .font(.headline)
                .padding(.horizontal)
            
            let efficiency = itemManager.getUsageEfficiency()
            
            VStack(spacing: 16) {
                UsageGroupView(
                    title: "高频使用",
                    items: efficiency.highUsage,
                    color: .green
                )
                
                UsageGroupView(
                    title: "低频使用",
                    items: efficiency.lowUsage,
                    color: .orange
                )
                
                UsageGroupView(
                    title: "从未使用",
                    items: efficiency.unused,
                    color: .red
                )
            }
            .padding(.horizontal)
        }
    }
}

struct UsageGroupView: View {
    let title: String
    let items: [Item]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(color)
                
                Spacer()
                
                Text("\(items.count)件")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if items.isEmpty {
                Text("暂无数据")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(items.prefix(3)) { item in
                    Text("• \(item.name)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if items.count > 3 {
                    Text("...还有\(items.count - 3)件")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct StatCardView: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.primary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}
