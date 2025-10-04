import SwiftUI

@main
struct FindThingsApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate // Add AppDelegate adaptor
    // 使用懒加载的方式初始化服务，避免在init中进行复杂的异步操作
    @StateObject private var mysqlService = MySQLService()
    @StateObject private var authService: AuthService
    @StateObject private var itemManager: ItemManager
    
    init() {
        print("FindThingsApp init started")
        
        // 初始化输入助手禁用器，解决约束冲突问题
        _ = InputAssistantDisabler.shared
        print("InputAssistantDisabler initialized")
        
        // 创建MySQL服务
        let tempMySQLService = MySQLService()
        print("MySQLService created")
        
        // 创建认证服务
        let tempAuthService = AuthService(mysqlService: tempMySQLService)
        print("AuthService created")
        
        // 创建物品管理器
        let tempItemManager = ItemManager(authService: tempAuthService, mysqlService: tempMySQLService)
        print("ItemManager created")
        
        // 初始化StateObject
        _mysqlService = StateObject(wrappedValue: tempMySQLService)
        _authService = StateObject(wrappedValue: tempAuthService)
        _itemManager = StateObject(wrappedValue: tempItemManager)
        print("FindThingsApp init completed")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(itemManager)
                .environmentObject(mysqlService)
                .environmentObject(authService)
                .onAppear {
                    // 应用启动后预加载图片
                    Task {
                        await itemManager.preloadImages()
                    }
                }
        }
    }
}
