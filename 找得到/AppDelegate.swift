import UIKit
import SwiftUI

class AppDelegate: UIResponder, UIApplicationDelegate {
    
    // 创建必要的服务实例
    private let mysqlService = MySQLService()
    private let authService = AuthService(mysqlService: MySQLService())
    
    // 全局的ItemManager实例，供IntentHandler访问
    let itemManager: ItemManager
    
    override init() {
        // 初始化ItemManager，传入必要的服务实例
        self.itemManager = ItemManager(authService: authService, mysqlService: mysqlService)
        super.init()
    }
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        print("AppDelegate didFinishLaunchingWithOptions")
        
        // 初始化并加载物品
        Task {
            await itemManager.loadInitialData()
        }
        
        return true
    }
    
    // 返回应用的主窗口
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
    
    // 处理场景断开连接
    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // 可以在这里清理不再需要的资源
    }
}
