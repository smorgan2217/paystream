import SwiftUI

struct SettingsScreen: View {
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink("Appearance") { AppearanceScreen() }
                    NavigationLink("Check-in trial") { TrialScreen() }
                    NavigationLink("About") { AboutScreen() }
                }
                .listRowBackground(theme.card)
            }
            .themedList("Settings")
        }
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
    @Environment(TrialModel.self) private var trial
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
                LabeledContent("First opened", value: trial.firstOpened.formatted(date: .abbreviated, time: .shortened))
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

/// Only in Milestone 1.
struct TrialScreen: View {
    @Environment(TrialModel.self) private var trial
    @Environment(\.theme) private var theme

    var body: some View {
        List {
            Section {
                LabeledContent("Today in the trial", value: trial.today.withDay)
                Button("Go to the next day") { trial.nextDay() }
                Button("Start over") { trial.startOver() }
            } footer: {
                Text("The accounts and figures are made up. Move the days along to see how a check-in holds up. Start over puts everything back to Fri, Mar 13.")
                    .foregroundStyle(theme.secondary)
            }
            .listRowBackground(theme.card)
            if trial.cannotSave {
                Section { Text("The last change could not be saved on this device.").foregroundStyle(theme.attention) }
                    .listRowBackground(theme.card)
            }
        }
        .themedList("Check-in trial")
        .navigationBarTitleDisplayMode(.inline)
    }
}
