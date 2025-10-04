import SwiftUI

struct VoiceButlerButton: View {
    @ObservedObject var itemManager: ItemManager
    @StateObject private var voice = VoiceButlerService.shared

    var body: some View {
        Button(action: { voice.toggleListening(itemManager: itemManager) }) {
            HStack(spacing: 8) {
                Image(systemName: voice.isListening ? "mic.fill" : "mic")
                Text(voice.isListening ? "正在聆听…" : "语音管家")
            }
        }
        .padding(10)
        .background(voice.isListening ? Color.red.opacity(0.15) : Color.blue.opacity(0.15))
        .cornerRadius(10)
        .overlay(
            VStack(alignment: .leading, spacing: 4) {
                if !voice.lastTranscript.isEmpty { Text("识别：\(voice.lastTranscript)").font(.footnote) }
                if !voice.lastActionResult.isEmpty { Text(voice.lastActionResult).font(.footnote).foregroundColor(.secondary) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 40)
        )
    }
}


