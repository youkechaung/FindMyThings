import SwiftUI
import UIKit

/// 用于在SwiftUI中显示系统分享菜单的视图组件
struct ActivityViewController: UIViewControllerRepresentable {
    /// 要分享的项目数组
    let activityItems: [Any]
    /// 应用程序活动类型，默认为空
    let applicationActivities: [UIActivity]? = nil
    /// 要排除的活动类型，默认为空
    let excludedActivityTypes: [UIActivity.ActivityType]? = nil
    
    /// 创建并配置UIActivityViewController
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )
        controller.excludedActivityTypes = excludedActivityTypes
        
        // 设置完成后自动关闭
        controller.completionWithItemsHandler = {
            (activityType: UIActivity.ActivityType?, completed: Bool, 
             returnedItems: [Any]?, error: Error?) in
            
            if let completionHandler = context.coordinator.completionHandler {
                completionHandler(activityType, completed, returnedItems, error)
            }
        }
        
        return controller
    }
    
    /// 更新UIViewController（此实现中不需要）
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
    
    /// 创建协调器以处理UIViewController事件
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    /// 协调器类，用于在SwiftUI和UIKit之间传递事件
    class Coordinator {
        let parent: ActivityViewController
        var completionHandler: ((UIActivity.ActivityType?, Bool, [Any]?, Error?) -> Void)?
        
        init(_ parent: ActivityViewController) {
            self.parent = parent
        }
    }
}

/// ActivityViewController的预览提供者
struct ActivityViewController_Previews: PreviewProvider {
    static var previews: some View {
        ActivityViewController(activityItems: ["测试分享文本", URL(string: "https://example.com")!])
    }
}