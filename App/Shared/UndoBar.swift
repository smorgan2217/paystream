import Combine
import SwiftUI
import UIKit

/// A short-lived message with Undo, after anything is saved.
struct UndoBar: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    /// Hidden while the keyboard is up, so it never sits over a box being typed in.
    @State private var keyboardUp = false

    var body: some View {
        bar
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardUp = true }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardUp = false }
    }

    @ViewBuilder private var bar: some View {
        if let undo = book.undo, !keyboardUp {
            HStack(spacing: 12) {
                Text(undo.words).font(.subheadline).foregroundStyle(theme.ink)
                Spacer(minLength: 0)
                Button("Undo") { book.undoLast() }.buttonStyle(SmallButtonStyle())
            }
            .padding(.leading, 18)
            .padding([.vertical, .trailing], 8)
            .background(theme.card, in: .rect(cornerRadius: 26))
            .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(theme.edge, lineWidth: 1) }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .frame(maxWidth: 560)
            .task(id: undo.id) {
                AccessibilityNotification.Announcement("\(undo.words). Undo is available.").post()
                try? await Task.sleep(for: .seconds(8))
                if !Task.isCancelled { book.forget(undo) }
            }
        }
    }
}
