//
//  ContentView.swift
//  找得到
//
//  Created by chloe on 2025/2/7.
//

import SwiftUI
import AVFoundation
import Speech

struct ContentView: View {
    // These @EnvironmentObject, @State, and @StateObject declarations will be re-added
    // as part of the overall fix, but for now we start with a clean minimal structure.
    @EnvironmentObject private var itemManager: ItemManager
    @EnvironmentObject private var authService: AuthService
    @EnvironmentObject private var mysqlService: MySQLService
    @State private var showingAddItem = false
    @State private var showingImageAnalysis = false
    @State private var showingChat = false
    @State private var searchText = ""
    @State private var messages: [Message] = []
    @State private var newMessage = ""
    @State private var isLoading = false
    @State private var isRecording = false
    @State private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @State private var recognitionTask: SFSpeechRecognitionTask?
    @State private var showingSpeechAlert = false
    @State private var speechAlertMessage = ""
    @StateObject private var keyboardHandler = KeyboardHandler()
    
    // 语音相关属性
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private let audioEngine = AVAudioEngine()
    
    var body: some View {
        Group {
            if authService.isAuthenticated { 
                TabView {
                    HomeView(
                        searchText: $searchText,
                        itemManager: itemManager,
                        authService: authService,
                        showingAddItem: $showingAddItem,
                        showingImageAnalysis: $showingImageAnalysis
                    )
                    .tabItem {
                        Image(systemName: "house.fill")
                        Text("首页")
                    }
                    
                    StatsView() // Removed itemManager: itemManager
                    .tabItem {
                        Image(systemName: "chart.bar.fill")
                        Text("统计")
                    }
                    
                    ChatView(
                        messages: $messages,
                        newMessage: $newMessage,
                        isLoading: $isLoading,
                        isRecording: $isRecording, // Changed to Binding
                        onSend: sendMessage,
                        onRecord: toggleRecording
                    )
                    .tabItem {
                        Image(systemName: "message.fill")
                        Text("管家")
                    }
                    
                    SettingsView(itemManager: itemManager)
                    .tabItem {
                        Image(systemName: "gearshape.fill")
                        Text("设置")
                    }
                }
                .accentColor(.blue)
            .fullScreenCover(isPresented: $showingChat) {
                ChatView(
                    messages: $messages,
                    newMessage: $newMessage,
                    isLoading: $isLoading,
                        isRecording: $isRecording,
                    onSend: sendMessage,
                    onRecord: toggleRecording
                )
            }
            .alert("语音识别", isPresented: $showingSpeechAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(speechAlertMessage)
            }
            .onAppear {
                requestSpeechAuthorization()
            }
            } else {
                NavigationView {
                LoginView()
            }
        }
    }
    }
    
    // 发送消息
    private func sendMessage() {
        guard !newMessage.isEmpty else { return }
        print("发送消息：\(newMessage)")
        
        let userMessage = Message(content: newMessage, isUser: true)
        messages.append(userMessage)
        
        // 保存当前消息内容并清空输入
        let currentMessage = newMessage
        let isVoiceMessage = isRecording // 记录是否是语音消息
        newMessage = ""
        isLoading = true
        
        // 处理用户的问题
        processUserQuery(currentMessage) { response in
            DispatchQueue.main.async {
                print("准备回复：\(response)")
                
                let assistantMessage = Message(content: response, isUser: false)
                self.messages.append(assistantMessage)
                
                // 只有在用户使用语音时才用语音回答
                if isVoiceMessage {
                    SpeechManager.shared.speak(response)
                }
                
                self.isLoading = false
            }
        }
    }
    
    private func processUserQuery(_ query: String, completion: @escaping (String) -> Void) {
        print("处理用户查询：\(query)")
        let normalizedQuery = query.lowercased()
        
        // 只处理以"管家"开头的查询
        guard normalizedQuery.hasPrefix("管家") else {
            // 准备物品信息
            let systemPrompt = """
            你是一个智能助手，帮助用户管理和查找他们的物品。根据以下物品信息回答用户的问题：

            物品列表：
            \(self.itemManager.items.map { item in
                """
                - \(item.name)：
                  位置：\(item.location)
                  价格：\(String(format: "%.2f", item.estimatedPrice))元
                  状态：\(item.isInUse ? "使用中" : "可用")
                  描述：\(item.description)
                  分类：\(item.categoryLevel1)
                """
            }.joined(separator: "\n"))

            统计信息：
            - 物品总数：\(self.itemManager.items.count)件
            - 总价值：\(String(format: "%.2f", self.itemManager.getTotalValue()))元
            - 使用中物品：\(self.itemManager.getInUseItems().count)件
            - 可用物品：\(self.itemManager.getAvailableItems().count)件
            - 位置分布：\(Dictionary(grouping: self.itemManager.items) { $0.location }.map { "\($0.key): \($0.value.count)件" }.joined(separator: "、"))

            请用简短的语言回答用户的问题。如果问题涉及具体物品，请提供该物品的位置、价格和使用状态等信息。
            """
            
            print("开始调用 AI 服务...")
            
            AIService.shared.performWebSearch(query: query, systemPrompt: systemPrompt) { result in
                print("收到 AI 服务响应：\(result ?? "nil")")
                completion(result ?? "抱歉，我暂时无法回答这个问题。请稍后再试。")
            }
            return
        }
        
        // 移除"管家"前缀后的查询内容
        let actualQuery = String(normalizedQuery.dropFirst(2))
        var response: String?
        
        // 首先尝试使用复杂查询处理
        response = self.itemManager.processComplexQuery(actualQuery)
        if response != nil {
            completion(response!)
            return
        }
        
        // 处理总价值查询
        if actualQuery.contains("总价值") || actualQuery.contains("总共值") {
            let totalValue = self.itemManager.getTotalValue()
            response = "所有物品的总价值为 \(String(format: "%.2f", totalValue)) 元"
        }
        
        // 处理位置物品数量查询
        else if actualQuery.contains("多少个") || actualQuery.contains("几个") {
            for location in self.itemManager.getAllLocations() {
                if actualQuery.contains(location.lowercased()) {
                    let items = self.itemManager.itemsInLocation(location)
                    let inUseItems = self.itemManager.getInUseItemsInLocation(location)
                    response = "\(location)总共有\(items.count)个物品，其中\(inUseItems.count)个正在使用中"
                    break
                }
            }
        }
        
        // 处理使用状态查询
        else if actualQuery.contains("正在用") || actualQuery.contains("使用中") || actualQuery.contains("在用") {
            let inUseItems = self.itemManager.getInUseItems()
            if inUseItems.isEmpty {
                response = "目前没有正在使用的物品"
            }
            else {
                let itemsDesc = inUseItems.map { "\($0.name)（在\($0.location)）" }.joined(separator: "、")
                response = "正在使用的物品有：\(itemsDesc)"
            }
        }
        
        // 处理可用状态查询
        else if actualQuery.contains("可以用") || actualQuery.contains("能用") || actualQuery.contains("空闲") {
            let availableItems = self.itemManager.getAvailableItems()
            if availableItems.isEmpty {
                response = "目前所有物品都在使用中"
            }
            else {
                let itemsDesc = availableItems.map { "\($0.name)（在\($0.location)）" }.joined(separator: "、")
                response = "可以使用的物品有：\(itemsDesc)"
            }
        }
        
        // 处理位置总价值查询
        else if actualQuery.contains("值多少") || actualQuery.contains("价值") {
            for location in self.itemManager.getAllLocations() {
                if actualQuery.contains(location.lowercased()) {
                    let locationValue = self.itemManager.getTotalValueByLocation()
                        .first { $0.location.lowercased() == location.lowercased() }?.value ?? 0
                    let items = self.itemManager.itemsInLocation(location)
                    let inUseItems = self.itemManager.getInUseItemsInLocation(location)
                    response = "\(location)的物品总价值为 \(String(format: "%.2f", locationValue)) 元，共有\(items.count)个物品，其中\(inUseItems.count)个正在使用中"
                    break
                }
            }
        }
        
        // 处理最贵物品查询
        else if actualQuery.contains("最贵") || actualQuery.contains("价值最高") {
            let valuableItems = self.itemManager.getMostValuableItems(limit: 3)
            if !valuableItems.isEmpty {
                let itemsDesc = valuableItems.map { 
                    "\($0.name)（\(String(format: "%.2f", $0.estimatedPrice))元，\($0.isInUse ? "使用中" : "可用")）" 
                }.joined(separator: "、")
                response = "最贵的物品是：\(itemsDesc)"
            }
        }
        
        // 处理位置查询
        else {
            for item in self.itemManager.items {
                let itemName = item.name.lowercased()
                if actualQuery.contains(itemName) && 
                   (actualQuery.contains("在哪") || 
                    actualQuery.contains("位置") || 
                    actualQuery.contains("找") || 
                    actualQuery.contains("where")) {
                    let status = item.isInUse ? "正在使用中" : "可以使用"
                    response = "\(item.name)在\(item.location)，\(status)。"
                    break
                }
            }
        }
        
        // 如果没有匹配的查询，使用AI服务
        if response == nil {
            let systemPrompt = """
            你是一个智能物品管理助手，帮助用户管理和查找他们的物品。根据用户的问题提供准确的回答。
            
            请用简短的语言回答用户的问题。如果问题涉及具体物品，请提供该物品的位置、价格和使用状态等信息。
            """
            
            print("开始调用 AI 服务...")
            
            AIService.shared.performWebSearch(query: query, systemPrompt: systemPrompt) { result in
                print("收到 AI 服务响应：\(result ?? "nil")")
                completion(result ?? "抱歉，我暂时无法回答这个问题。请稍后再试。")
            }
            return
        }
        
        completion(response ?? "抱歉，我不太明白您的意思。")
    }
    
    // 切换录音状态
    private func toggleRecording() {
        if isRecording {
            // 停止录音
            stopRecording()
            isRecording = false
        } else {
            // 开始录音
            startRecording()
        }
    }
    
    // 开始录音
    private func startRecording() {
        // 检查权限
        guard speechRecognizer?.isAvailable == true else {
            speechAlertMessage = "语音识别不可用"
            showingSpeechAlert = true
            return
        }
        
        // 取消之前的识别任务
        recognitionTask?.cancel()
        
        do {
            // 创建音频会话
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            // 创建识别请求
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            guard let recognitionRequest = recognitionRequest else {
                print("无法创建识别请求")
                return
            }
            
            recognitionRequest.shouldReportPartialResults = true
            
            // 创建音频引擎节点
            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { (buffer, when) in
                recognitionRequest.append(buffer)
            }
            
            // 开始音频引擎
            audioEngine.prepare()
            try audioEngine.start()
            
            isRecording = true
            
            // 开始识别任务
            recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { (result, error) in
                var isFinal = false
                
                if let result = result {
                    self.newMessage = result.bestTranscription.formattedString
                    isFinal = result.isFinal
                }
                
                if error != nil || isFinal {
                    self.audioEngine.stop()
                    inputNode.removeTap(onBus: 0)
                    
                    self.recognitionRequest = nil
                    self.recognitionTask = nil
                    
                    if isFinal {
                        self.isRecording = false
                        // 自动发送消息
                        self.sendMessage()
                    }
                }
            }
        } catch {
            print("录音错误: \(error)")
            isRecording = false
        }
    }
    
    // 停止录音
    private func stopRecording() {
        audioEngine.stop()
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest = nil
        recognitionTask = nil
    }
    
    // 请求语音识别权限
    private func requestSpeechAuthorization() {
        // 检查是否已经有权限
        if speechRecognizer?.isAvailable == true {
            return
        }
        
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized:
                    break
                case .denied:
                    speechAlertMessage = "请在设置中允许语音识别权限"
                    showingSpeechAlert = true
                case .restricted:
                    speechAlertMessage = "设备不支持语音识别"
                    showingSpeechAlert = true
                case .notDetermined:
                    speechAlertMessage = "请允许语音识别权限"
                    showingSpeechAlert = true
                @unknown default:
                    speechAlertMessage = "语音识别出现未知错误"
                    showingSpeechAlert = true
                }
            }
        }
    }
}






