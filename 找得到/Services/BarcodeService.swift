import Foundation

class BarcodeService {
    private let appCode = "dee85159b8044cdbb64bf6931d364069"
    private let host = "https://jumbarcode.market.alicloudapi.com"
    private let path = "/bar-code/query"
    private let method = "POST"
    
    struct BarcodeResponse: Codable {
        let code: Int
        let msg: String
        let taskNo: String
        let data: BarcodeData?
        
        struct BarcodeData: Codable {
            let code: String // 条形码
            let goodsName: String // 商品名称
            let goodsType: String // 商品分类
            let trademark: String? // 品牌
            let spec: String? // 规格
            let note: String? // 备注信息
            let price: String? // 参考价格
            let ycg: String? // 原产地
            let manuName: String? // 厂商
            let manuAddress: String? // 厂商地址
            let qs: String? // 生产许可证号
            let nw: String? // 净重
            let description: String? // 形态描述
            let gw: String? // 毛重
            let width: String? // 宽
            let hight: String? // 高
            let depth: String? // 深
            let gpc: String? // gpc分类代码
            let gpcType: String? // gpc分类名称
            let keyword: String? // 关键词
            let imgList: [String] // 条码中心图片列表
        }
    }
    
    func queryBarcode(_ barcode: String) async throws -> BarcodeResponse.BarcodeData {
        guard let url = URL(string: host + path) else {
            throw NSError(domain: "BarcodeService", code: -1, userInfo: [NSLocalizedDescriptionKey: "无效的URL"])
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("APPCODE \(appCode)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        
        let body = "code=\(barcode)"
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "BarcodeService", code: -2, userInfo: [NSLocalizedDescriptionKey: "无效的响应"])
        }
        
        guard httpResponse.statusCode == 200 else {
            throw NSError(domain: "BarcodeService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "请求失败，状态码：\(httpResponse.statusCode)"])
        }
        
        let decoder = JSONDecoder()
        let barcodeResponse = try decoder.decode(BarcodeResponse.self, from: data)
        
        guard let barcodeData = barcodeResponse.data else {
            throw NSError(domain: "BarcodeService", code: -3, userInfo: [NSLocalizedDescriptionKey: "未找到条码信息"])
        }
        
        return barcodeData
    }
}