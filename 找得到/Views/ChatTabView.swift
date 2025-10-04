import SwiftUI

struct ChatTabView: View {
    @Binding var messages: [Message]
    @Binding var newMessage: String
    @Binding var isLoading: Bool
    @Binding var isRecording: Bool
    let onSend: () -> Void
    let onRecord: () -> Void
    
    var body: some View {
        ChatView(
            messages: $messages,
            newMessage: $newMessage,
            isLoading: $isLoading,
            isRecording: $isRecording,
            onSend: onSend,
            onRecord: onRecord
        )
    }
}
