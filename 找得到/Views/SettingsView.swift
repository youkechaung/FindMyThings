import SwiftUI

struct SettingsView: View {
    @ObservedObject var itemManager: ItemManager
    @EnvironmentObject var authService: AuthService
    @State private var showingExportAlert = false
    @State private var showingImportAlert = false
    
    var body: some View {
        NavigationView {
        List {
                Section {
                    SettingsRowView(
                        icon: "square.and.arrow.up",
                        title: "导出数据",
                        action: { showingExportAlert = true }
                    )
                    
                    SettingsRowView(
                        icon: "square.and.arrow.down",
                        title: "导入数据",
                        action: { showingImportAlert = true }
                    )
                }
                
                Section {
                    SettingsRowView(
                        icon: "trash",
                        title: "清空所有数据",
                        isDestructive: true,
                        action: { }
                    )
                }
                
                Section {
                    // 显示注册账号和邮箱
                    HStack {
                        Text("注册账号")
                        Spacer()
                        Text(authService.currentUser?.email ?? "未登录")
                            .foregroundColor(.secondary)
                            .font(.subheadline)
                    }
                    .padding(.vertical, 8)
                    
                    HStack {
                        Text("邮箱")
                        Spacer()
                        Text(authService.currentUser?.email ?? "未登录")
                            .foregroundColor(.secondary)
                            .font(.subheadline)
                    }
                    .padding(.vertical, 8)
                    
                    SettingsRowView(
                        icon: "arrow.right.square",
                        title: "退出登录",
                        isDestructive: true,
                        action: {
                            Task { await authService.signOut() }
                        }
                    )
                } header: {
                    Text("账户")
                }
                
                Section {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
        }
        .alert("导出数据", isPresented: $showingExportAlert) {
            Button("确定") { }
            Button("取消", role: .cancel) { }
        } message: {
            Text("导出功能正在开发中")
        }
        .alert("导入数据", isPresented: $showingImportAlert) {
            Button("确定") { }
            Button("取消", role: .cancel) { }
        } message: {
            Text("导入功能正在开发中")
        }
    }
}

struct SettingsRowView: View {
    let icon: String
    let title: String
    let isDestructive: Bool
    let action: () -> Void
    
    init(icon: String, title: String, isDestructive: Bool = false, action: @escaping () -> Void) {
        self.icon = icon
        self.title = title
        self.isDestructive = isDestructive
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(isDestructive ? .red : .blue)
                    .frame(width: 24)
                
                Text(title)
                    .foregroundColor(isDestructive ? .red : .primary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.gray)
                    .font(.caption)
            }
        }
    }
}
