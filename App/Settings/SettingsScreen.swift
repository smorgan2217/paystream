import BookStore
import SwiftUI

struct SettingsScreen: View {
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink("Accounts and pay") { AccountsScreen() }
                    NavigationLink("Appearance") { AppearanceScreen() }
                    NavigationLink("Sample figures") { SampleScreen() }
                    NavigationLink("About") { AboutScreen() }
                }
                .listRowBackground(theme.card)
            }
            .themedList("Settings")
        }
        .safeAreaInset(edge: .bottom) { UndoBar() }
    }
}

extension View {
    func themedList(_ title: String) -> some View { modifier(ThemedList(title: title)) }
}

private struct ThemedList: ViewModifier {
    let title: String
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content.scrollContentBackground(.hidden).background(theme.background).navigationTitle(title)
    }
}

struct AboutScreen: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    private func info(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "unknown" }

    var body: some View {
        List {
            Section {
                LabeledContent("Version", value: info("CFBundleShortVersionString"))
                LabeledContent("Built", value: info("PSBuildDate"))
                LabeledContent("Commit", value: info("PSCommit"))
            }
            .listRowBackground(theme.card)
            Section {
                LabeledContent("First opened", value: book.firstOpened.formatted(date: .abbreviated, time: .shortened))
            } footer: {
                Text("This time is saved on the device the first time PayStream opens. If it stays the same after installing a new build, your data was kept.")
                    .foregroundStyle(theme.secondary)
            }
            .listRowBackground(theme.card)
        }
        .themedList("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The made-up figures, until real ones are entered.
struct SampleScreen: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    @State private var askingToClear = false

    var body: some View {
        List {
            if book.isSample {
                Section {
                    LabeledContent("Today in the sample", value: book.today.withDay)
                    Button("Go to the next day") { book.nextDay() }
                    Button("Start the sample over") { book.loadSample() }
                } footer: {
                    Text("These accounts and figures are made up. Move the days along to see how a check-in holds up. Starting over puts everything back to Fri, Mar 13.")
                        .foregroundStyle(theme.secondary)
                }
                .listRowBackground(theme.card)
            }
            Section {
                if askingToClear {
                    Text(book.isSample ? "Remove the sample accounts, bills and check-ins?" : "Remove every account, bill and check-in on this phone? This can’t be undone.")
                    Button("Clear everything", role: .destructive) { askingToClear = false; book.clearEverything() }
                        .accessibilityIdentifier("confirm-clear")
                    Button("Cancel") { askingToClear = false }
                } else if !book.ledger.accounts.isEmpty {
                    Button("Clear everything", role: .destructive) { askingToClear = true }
                }
                if !book.isSample {
                    Button("Load the sample figures") { book.loadSample() }
                        .disabled(!book.ledger.accounts.isEmpty)
                }
            } footer: {
                if !book.isSample, !book.ledger.accounts.isEmpty {
                    Text("Clear your own figures first to load the sample.").foregroundStyle(theme.secondary)
                }
            }
            .listRowBackground(theme.card)
            if book.failure?.place == .sample, let words = book.failure?.words {
                Section { Text(words).foregroundStyle(theme.attention) }.listRowBackground(theme.card)
            }
        }
        .themedList("Sample figures")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.default, value: askingToClear)
    }
}

/// Shown in place of everything when the kept figures can't be read. Nothing is written or replaced.
struct CannotOpenScreen: View {
    let problem: StoreProblem
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "exclamationmark.lock").font(.largeTitle).foregroundStyle(theme.attention).accessibilityHidden(true)
                Text("PayStream couldn’t read what it keeps on this phone.").font(.title2.bold())
                Text(reason)
                Text("Nothing has been changed or deleted, and PayStream won’t save anything until this is sorted out.")
                Text("Restoring from an encrypted copy arrives in Sprint 2.6. Until then, tell Claude what this screen says.")
                    .foregroundStyle(theme.secondary)
            }
            .padding(24)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background { theme.background.ignoresSafeArea() }
    }

    private var reason: String {
        switch problem {
        case .damaged: "The file is damaged, or isn’t a PayStream file."
        case .newer(let version): "It was saved by a newer version of PayStream (form \(version)). Install the latest build."
        }
    }
}
