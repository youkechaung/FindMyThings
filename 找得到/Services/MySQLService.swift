import Foundation
import UIKit

class MySQLService: ObservableObject {
    private let baseURL = "http://60.205.199.206:8080" // 你的阿里云服务器地址
    private let session = URLSession.shared
    
    init() {
        print("初始化 MySQL 服务...")
        print("服务器地址: \(baseURL)")
    }
    
    // MARK: - 用户管理
    
    func createUser(user: AppUser) async throws {
        print("Creating user in MySQL: \(user.email)")
        let url = URL(string: "\(baseURL)/api/users")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(user)
        
        let (_, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("User creation response: \(httpResponse.statusCode)")
        }
    }
    
    func getUserByEmail(email: String) async throws -> AppUser? {
        print("Fetching user by email: \(email)")
        let url = URL(string: "\(baseURL)/api/users/email/\(email)")!
        let (data, _) = try await session.data(from: url)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let users: [AppUser] = try decoder.decode([AppUser].self, from: data)
        return users.first
    }
    
    func getUserByID(userID: UUID) async throws -> AppUser? {
        print("Fetching user by ID: \(userID)")
        let url = URL(string: "\(baseURL)/api/users/\(userID.uuidString)")!
        let (data, _) = try await session.data(from: url)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let users: [AppUser] = try decoder.decode([AppUser].self, from: data)
        return users.first
    }
    
    func updateUser(user: AppUser) async throws {
        print("Updating user: \(user.email)")
        let url = URL(string: "\(baseURL)/api/users/\(user.id.uuidString)")!
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(user)
        
        let (_, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("User update response: \(httpResponse.statusCode)")
        }
    }
    
    // MARK: - 物品管理
    
    func fetchItems(userID: UUID) async throws -> [Item] {
        print("Fetching items for user: \(userID)")
        let url = URL(string: "\(baseURL)/api/items/user/\(userID.uuidString)")!
        let (data, _) = try await session.data(from: url)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let items: [Item] = try decoder.decode([Item].self, from: data)
        print("Fetched \(items.count) items for user \(userID)")
        return items
    }
    
    func saveItems(items: [Item], userID: UUID) async throws {
        print("Saving \(items.count) items for user: \(userID)")
        let url = URL(string: "\(baseURL)/api/items/batch")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let batchRequest = BatchItemRequest(userID: userID, items: items)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(batchRequest)
        
        let (_, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("Batch save response: \(httpResponse.statusCode)")
        }
    }
    
    func uploadItem(item: Item, userID: UUID) async throws {
        print("Uploading single item: \(item.name)")
        let url = URL(string: "\(baseURL)/api/items")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let itemRequest = ItemRequest(userID: userID, item: item)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(itemRequest)
        
        let (_, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("Item upload response: \(httpResponse.statusCode)")
        }
    }
    
    func updateItem(item: Item, userID: UUID) async throws {
        print("Updating item: \(item.name)")
        let url = URL(string: "\(baseURL)/api/items/\(item.id.uuidString)")!
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let itemRequest = ItemRequest(userID: userID, item: item)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(itemRequest)
        
        let (_, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("Item update response: \(httpResponse.statusCode)")
        }
    }
    
    func deleteItem(item: Item, userID: UUID) async throws {
        print("Deleting item: \(item.name)")
        let url = URL(string: "\(baseURL)/api/items/\(item.id.uuidString)")!
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        
        let (_, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("Item deletion response: \(httpResponse.statusCode)")
        }
    }
    
    // MARK: - 图片上传
    
    func uploadImage(imageData: Data, fileName: String) async throws -> String {
        print("Uploading image: \(fileName)")
        let url = URL(string: "\(baseURL)/api/upload")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        let (data, response) = try await session.data(for: request)
        if let httpResponse = response as? HTTPURLResponse {
            print("Image upload response: \(httpResponse.statusCode)")
        }
        
        let uploadResponse = try JSONDecoder().decode(UploadResponse.self, from: data)
        return uploadResponse.url
    }
    
    // MARK: - 用户信息
    
    func fetchUserInfo(userID: UUID) async throws -> UserInfo? {
        print("Fetching user info for: \(userID)")
        let url = URL(string: "\(baseURL)/api/userinfo/\(userID.uuidString)")!
        let (data, _) = try await session.data(from: url)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let userInfos: [UserInfo] = try decoder.decode([UserInfo].self, from: data)
        return userInfos.first
    }
}

// MARK: - 请求模型

struct BatchItemRequest: Codable {
    let userID: UUID
    let items: [Item]
}

struct ItemRequest: Codable {
    let userID: UUID
    let item: Item
}

struct UploadResponse: Codable {
    let url: String
}

struct UserInfo: Codable {
    let user_id: String
    let user_name: String?
    let phone_number: String?
    let email: String?
    let created_at: String?
    let updated_at: String?
}
