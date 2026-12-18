import BookStore
import Combine
import SwiftUI
import UIKit

@main
struct PayStreamApp: App {
    @State private var appearance = Appearance()
    @State private var book = BookModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            Themed(appearance: appearance) {
                if let problem = book.problem { CannotOpenScreen(problem: problem) } else { MainTabs() }
            }
            .environment(appearance)
            .environment(book)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in book.newDay() }
        }
        .onChange(of: phase) { _, now in if now == .active { book.newDay() } }
    }
}

/// The five tabs. On an iPad they can become a sidebar.
struct MainTabs: View {
    private enum Place: Hashable { case today, timeline, bills, inbox, settings }

    @State private var place = Place.today
    @Environment(\.theme) private var theme

    var body: some View {
        TabView(selection: $place) {
            Tab("Today", systemImage: "sun.max", value: .today) { TodayScreen() }
            Tab("Timeline", systemImage: "chart.xyaxis.line", value: .timeline) {
                LaterScreen(title: "Timeline", symbol: "chart.xyaxis.line", words: "Your balance day by day, up to a year ahead.", milestone: 2)
            }
            Tab("Bills", systemImage: "list.bullet.rectangle.portrait", value: .bills) { BillsScreen() }
            Tab("Inbox", systemImage: "tray", value: .inbox) {
                LaterScreen(title: "Inbox", symbol: "tray", words: "Bank statements, then bill emails.", milestone: 4)
            }
            Tab("Settings", systemImage: "gearshape", value: .settings) { SettingsScreen() }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(theme.accent)
    }
}

/// Holds the place of a tab that is not built yet, and says so.
struct LaterScreen: View {
    let title: String, symbol: String, words: String, milestone: Int
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label(title, systemImage: symbol).foregroundStyle(theme.ink)
            } description: {
                Text("\(words) Arrives in Milestone \(milestone).").foregroundStyle(theme.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.background)
            .navigationTitle(title)
        }
    }
}
