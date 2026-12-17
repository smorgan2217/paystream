import ForecastEngine
import SwiftUI

/// What is waiting on Seth. Later milestones add funding changes and bill emails here.
struct NeedsYou: View {
    @Environment(TrialModel.self) private var trial
    @Environment(\.theme) private var theme

    private struct Entry: Identifiable {
        let occurrence: Occurrence, words: String, canPay: Bool
        var id: OccurrenceID { occurrence.id }
    }

    var body: some View {
        let entries = entries
        if !entries.isEmpty {
            Text("Needs you").font(.title3.bold()).padding(.horizontal, 4).padding(.top, 6).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(entries) { entry in
                    if entry.id != entries.first?.id { Rectangle().fill(theme.line).frame(height: 1) }
                    row(entry)
                }
            }
            .card()
        }
    }

    private func row(_ entry: Entry) -> some View {
        Flexible {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.occurrence.name)
                Text(entry.words).font(.footnote).foregroundStyle(theme.attention)
            }
            Spacer(minLength: 0)
            Amount(cents: entry.occurrence.amount.magnitude)
            if entry.canPay {
                Button("Paid") { trial.markPaid(entry.occurrence) }
                    .buttonStyle(SmallButtonStyle())
                    .accessibilityLabel("Mark \(entry.occurrence.name) paid")
            }
        }
        .frame(minHeight: 60)
    }

    /// Bills he pays himself, from a week before they are due, then anything late.
    private var entries: [Entry] {
        let forecasts = trial.ledger.accounts.compactMap { trial.forecast(for: $0.id) }
        let toPay = forecasts.flatMap { forecast in
            (forecast.unconfirmed + forecast.days.prefix(60).flatMap(\.occurrences))
                .filter { $0.id.due <= trial.today + 7 && !$0.automatic && !$0.isMoneyIn && !$0.paid && $0.posting == nil }
        }
        let late = forecasts.flatMap(\.unconfirmed).filter { $0.state == .overdue }
        var seen = Set<OccurrenceID>()
        return toPay.compactMap { occurrence in
            guard seen.insert(occurrence.id).inserted else { return nil }
            let last = max(occurrence.lastDay, occurrence.id.due)
            return Entry(occurrence: occurrence, words: last < trial.today ? "Was due \(last.short), not paid" : "Due \(last.short), not paid", canPay: true)
        } + late.compactMap { occurrence in
            guard seen.insert(occurrence.id).inserted else { return nil }
            return Entry(occurrence: occurrence, words: "Expected \(occurrence.expected.short), not seen" + (occurrence.isMoneyIn ? ". Not counted" : ""), canPay: false)
        }
    }
}
