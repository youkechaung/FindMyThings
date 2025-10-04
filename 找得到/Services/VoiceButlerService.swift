import Foundation
import Combine
import AVFoundation
import Speech

@MainActor
final class VoiceButlerService: NSObject, ObservableObject {
    static let shared = VoiceButlerService()

    @Published var isListening: Bool = false
    @Published var lastTranscript: String = ""
    @Published var lastActionResult: String = ""

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var currentItemManager: ItemManager?

    private override init() {
        super.init()
    }

    // MARK: - Public API

    func toggleListening(itemManager: ItemManager) {
        if isListening { stopListening() } else { Task { await startListening(itemManager: itemManager) } }
    }

    func startListening(itemManager: ItemManager) async {
        currentItemManager = itemManager
        guard await requestPermissions() else {
            lastActionResult = "未获得语音识别或麦克风权限"
            SpeechManager.shared.speak(lastActionResult)
            return
        }

        do {
            try configureAudioSession()
            try startRecognition(itemManager: itemManager)
            isListening = true
            lastActionResult = "正在聆听，请说出指令，例如：添加钢笔，删除牙刷，修改牙刷的位置到书桌"
        } catch {
            resetRecognition()
            lastActionResult = "启动语音识别失败：\(error.localizedDescription)"
        }
    }

    func stopListening() {
        resetRecognition()
        isListening = false
        // 停止时不再重复处理，避免重复执行
        if !lastTranscript.isEmpty {
            SpeechManager.shared.speak("收到：\(lastTranscript)")
        }
    }

    // MARK: - Permissions

    private func requestPermissions() async -> Bool {
        let micGranted: Bool = await withCheckedContinuation { cont in
            if #available(iOS 17.0, *) {
                AVAudioApplication.requestRecordPermission { granted in cont.resume(returning: granted) }
            } else {
                AVAudioSession.sharedInstance().requestRecordPermission { granted in cont.resume(returning: granted) }
            }
        }

        let speechAuth = await withCheckedContinuation { (cont: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0) }
        }

        return micGranted && speechAuth == .authorized
    }

    // MARK: - Recognition Pipeline

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    private func startRecognition(itemManager: ItemManager) throws {
        resetRecognition()

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        self.recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                self.lastTranscript = result.bestTranscription.formattedString
                // 只在最终结果时处理，避免重复执行
                if result.isFinal {
                    self.handleTranscript(self.lastTranscript, itemManager: itemManager)
                }
            }
            if error != nil {
                self.stopListening()
            }
        }
    }

    private func resetRecognition() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        if audioEngine.isRunning { audioEngine.stop() }
        audioEngine.inputNode.removeTap(onBus: 0)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Understanding and Acting

    private func handleTranscript(_ text: String, itemManager: ItemManager) {
        let normalized = text
            .replacingOccurrences(of: "，", with: ",")
            .replacingOccurrences(of: "。", with: "")
            .trimmingCharacters(in: .whitespaces)

        if let name = matchAddCommand(in: normalized) {
            Task { await addItem(named: name, itemManager: itemManager) }
            return
        }

        if let name = matchDeleteCommand(in: normalized) {
            deleteItem(named: name, itemManager: itemManager)
            return
        }

        if let update = matchUpdateCommand(in: normalized) {
            updateItem(update, itemManager: itemManager)
            return
        }

        lastActionResult = "未理解的指令：\(text)"
    }

    private func addItem(named: String, itemManager: ItemManager) async {
        let item = Item(
            name: named,
            location: "未指定位置",
            description: "通过语音助手添加",
            categoryLevel1: "其他"
        )
        do {
            try await itemManager.addItem(item)
            lastActionResult = "已添加 \(named)"
            SpeechManager.shared.speak(lastActionResult)
        } catch {
            lastActionResult = "添加失败：\(error.localizedDescription)"
            SpeechManager.shared.speak(lastActionResult)
        }
    }

    private func deleteItem(named: String, itemManager: ItemManager) {
        let target = normalizeName(named)
        if let item = itemManager.items.first(where: { normalizeName($0.name) == target }) {
            itemManager.deleteItem(item)
            lastActionResult = "已删除 \(named)"
            SpeechManager.shared.speak(lastActionResult)
        } else {
            lastActionResult = "未找到名为 \(named) 的物品"
            SpeechManager.shared.speak(lastActionResult)
        }
    }

    private struct UpdateCommand {
        let name: String
        let field: Field
        let value: String
        enum Field { case location, price, quantity }
    }

    private func updateItem(_ cmd: UpdateCommand, itemManager: ItemManager) {
        let target = normalizeName(cmd.name)
        guard let index = itemManager.items.firstIndex(where: { normalizeName($0.name) == target }) else {
            lastActionResult = "未找到名为 \(cmd.name) 的物品"
            SpeechManager.shared.speak(lastActionResult)
            return
        }

        var item = itemManager.items[index]
        switch cmd.field {
        case .location:
            item.location = cmd.value
            itemManager.updateItem(item)
            lastActionResult = "已将 \(cmd.name) 的位置修改为 \(cmd.value)"
        case .price:
            let number = Double(cmd.value.filter { "0123456789.".contains($0) }) ?? 0
            item.estimatedPrice = number
            itemManager.updateItem(item)
            lastActionResult = "已将 \(cmd.name) 的价格修改为 \(number)"
        case .quantity:
            let number = Int(cmd.value.filter { "0123456789".contains($0) }) ?? 0
            item.quantity = max(0, number)
            itemManager.updateItem(item)
            lastActionResult = "已将 \(cmd.name) 的数量修改为 \(item.quantity)"
        }

        SpeechManager.shared.speak(lastActionResult)
    }

    // MARK: - Simple Chinese Command Parsing

    private func matchAddCommand(in text: String) -> String? {
        // "添加钢笔" / "添加一个钢笔" / "新增钢笔"
        let patterns = [
            "(?:添加|新增)(?:一个|一件)?([\\S]+)",
            "把([\\S]+)添加"
        ]
        return matchFirst(in: text, patterns: patterns)
    }

    private func matchDeleteCommand(in text: String) -> String? {
        // "删除钢笔" / "移除钢笔" / "把钢笔删除"
        let patterns = [
            "(?:删除|移除)(?:一个|一件)?([\\S]+)",
            "把([\\S]+)(?:删除|移除)"
        ]
        return matchFirst(in: text, patterns: patterns)
    }

    private func matchUpdateCommand(in text: String) -> UpdateCommand? {
        // 位置："修改钢笔的位置到书桌" / "把钢笔位置改为客厅"
        let locPatterns = [
            "(?:修改|把)(.+?)(?:的)?位置(?:到|为)?(.+)",
            "(.+?)位置(?:改为|到)(.+)"
        ]
        for p in locPatterns {
            if let (n, v) = matchPair(in: text, pattern: p) { return .init(name: n, field: .location, value: v) }
        }

        // 价格："修改钢笔的价格为10" / "把钢笔价格改为 35"
        let pricePatterns = [
            "(?:修改|把)(.+?)(?:的)?价格(?:为|改为)?(.+)",
            "(.+?)价格(?:改为|为)(.+)"
        ]
        for p in pricePatterns {
            if let (n, v) = matchPair(in: text, pattern: p) { return .init(name: n, field: .price, value: v) }
        }
        // 数量："修改钢笔的数量为3" / "把钢笔数量改为 5" / "增加钢笔数量到2"
        let qtyPatterns = [
            "(?:修改|把|增加)(.+?)(?:的)?数量(?:为|改为|到)?(.+)",
            "(.+?)数量(?:改为|为|到)(.+)"
        ]
        for p in qtyPatterns {
            if let (n, v) = matchPair(in: text, pattern: p) { return .init(name: n, field: .quantity, value: v) }
        }
        return nil
    }

    private func matchFirst(in text: String, patterns: [String]) -> String? {
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
               match.numberOfRanges >= 2,
               let r = Range(match.range(at: 1), in: text) {
                return normalizeName(String(text[r]))
            }
        }
        return nil
    }

    private func matchPair(in text: String, pattern: String) -> (String, String)? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)), match.numberOfRanges >= 3 else { return nil }
        guard let r1 = Range(match.range(at: 1), in: text), let r2 = Range(match.range(at: 2), in: text) else { return nil }
        let name = normalizeName(String(text[r1]))
        let value = String(text[r2]).trimmingCharacters(in: .whitespaces)
        return (name, value)
    }

    private func normalizeName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let withoutPunct = trimmed.replacingOccurrences(of: "，", with: "").replacingOccurrences(of: "。", with: "")
        if withoutPunct.hasSuffix("的") { // 兼容“椅子的”
            return String(withoutPunct.dropLast())
        }
        return withoutPunct
    }
}


