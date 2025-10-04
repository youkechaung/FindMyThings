import SwiftUI

struct SearchBar: View {
    @Binding var text: String
    var placeholder: String = "搜索"
    var onCommit: (() -> Void)? = nil
    var onCancel: (() -> Void)? = nil
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
                
            TextField(placeholder, text: $text, onCommit: {
                if let onCommit = onCommit {
                    onCommit()
                }
            })
            .autocapitalization(.none)
            .disableAutocorrection(true)
            
            if !text.isEmpty {
                Button(action: {
                    text = ""
                    if let onCancel = onCancel {
                        onCancel()
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct SearchBar_Previews: PreviewProvider {
    static var previews: some View {
        SearchBar(text: .constant(""))
            .padding()
            .previewLayout(.sizeThatFits)
    }
}