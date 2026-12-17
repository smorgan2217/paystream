import ForecastEngine
import SwiftUI

struct TodayScreen: View {
    @Environment(TrialModel.self) private var trial
    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var checkingIn: AccountID?

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        accounts
                        NeedsYou()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(maxWidth: 980)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .background { theme.background.ignoresSafeArea() }
                .navigationTitle("Today")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Text(trial.today.withDay).font(.subheadline).foregroundStyle(theme.secondary).fixedSize()
                    }
                    .sharedBackgroundVisibility(.hidden)
                }
                .onChange(of: checkingIn) { _, account in
                    guard let account else { return }
                    withAnimation(reduceMotion ? nil : .snappy) { scroller.scrollTo(account, anchor: .top) }
                }
            }
        }
        .safeAreaInset(edge: .bottom) { UndoBar() }
    }

    /// One column on an iPhone, two on an iPad.
    @ViewBuilder private var accounts: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: width == .regular ? 2 : 1)
        LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
            ForEach(trial.ledger.accounts) { account in
                AccountCard(account: account, isOpen: checkingIn == account.id) { open in
                    withAnimation(reduceMotion ? nil : .snappy) { checkingIn = open ? account.id : nil }
                }
                .id(account.id)
            }
        }
    }
}

/// A short-lived message with Undo, after anything is saved.
private struct UndoBar: View {
    @Environment(TrialModel.self) private var trial
    @Environment(\.theme) private var theme

    var body: some View {
        if let undo = trial.undo {
            HStack(spacing: 12) {
                Text(undo.words).font(.subheadline).foregroundStyle(theme.ink)
                Spacer(minLength: 0)
                Button("Undo") { trial.undoLast() }.buttonStyle(SmallButtonStyle())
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
                if !Task.isCancelled { trial.forget(undo) }
            }
        }
    }
}
