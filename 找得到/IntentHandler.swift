import Intents
import UIKit

// 意图处理类，用于处理Siri快捷方式
class IntentHandler: INExtension {    
    // 处理各种Siri意图
    override func handler(for intent: INIntent) -> Any? {
        return self
    }
    
    // 处理添加物品的意图
    @objc func handleAddItemIntent(_ intent: INIntent, with completionHandler: @escaping (NSObject) -> Void) {
        // 尝试从意图中获取物品名称
        if let itemName = intent.value(forKey: "itemName") as? String, !itemName.isEmpty {
            // 使用并发任务调用异步的 addItem 接口
            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                let itemManager = appDelegate.itemManager

                let newItem = Item(
                    name: itemName,
                    location: "未指定位置",
                    description: "通过Siri添加的物品",
                    categoryLevel1: "其他"
                )

                Task {
                    do {
                        try await itemManager.addItem(newItem)
                        let response = INIntentResponse()
                        response.setValue(1, forKey: "code")
                        DispatchQueue.main.async { completionHandler(response) }
                    } catch {
                        let response = INIntentResponse()
                        response.setValue(2, forKey: "code")
                        DispatchQueue.main.async { completionHandler(response) }
                    }
                }
            } else {
                let response = INIntentResponse()
                response.setValue(2, forKey: "code")
                completionHandler(response)
            }
        } else {
            // 创建需要更多信息的响应
            let response = INIntentResponse()
            response.setValue(2, forKey: "code") // 2 表示失败
            completionHandler(response)
        }
    }
}