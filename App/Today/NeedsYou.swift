import ForecastEngine
import SwiftUI

/// What is waiting on Seth. Later milestones add funding changes and bill emails here.
struct NeedsYou: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    private struct Entry: Identifiable {
        let occurrence: Occurrence, words: String, canPay: Bool, paid: Bool
        var id: OccurrenceID { occurrence.id }
    }

    var body: some View {
        let entries = entries
        if !entries.isEmpty || book.failure?.place == .needsYou {
            Text("Needs you").font(.title3.bold()).padding(.horizontal, 4).padding(.top, 6).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(entries) { entry in
                    if entry.id != entries.first?.id { Rectangle().fill(theme.line).frame(height: 1) }
                    row(entry)
                }
            }
            .card()
        }
        if book.failure?.place == .needsYou, let words = book.failure?.words {
            Text(words).font(.subheadline).foregroundStyle(theme.attention).padding(.horizontal, 4)
        }
    }

    private func row(_ entry: Entry) -> some View {
        Flexible {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.occurrence.name)
                Text(entry.words).font(.footnote).foregroundStyle(entry.paid ? theme.secondary : theme.attention)
            }
            Spacer(minLength: 0)
            Amount(cents: entry.occurrence.amount.magnitude)
            if entry.paid {
                Button("Not paid") { book.markPaid(entry.occurrence, false) }
                    .buttonStyle(SmallButtonStyle())
                    .accessibilityLabel("Mark \(entry.occurrence.name) not paid")
            } else if entry.canPay {
                Button("Paid") { book.markPaid(entry.occurrence) }
                    .buttonStyle(SmallButtonStyle())
                    .accessibilityLabel("Mark \(entry.occurrence.name) paid")
            }
        }
        .frame(minHeight: 60)
    }

    /// Bills he pays himself, from a week before they are due, then anything late. A bill marked paid stays,
    /// so it can be taken back, until a check-in sees it leave the account.
    private var entries: [Entry] {
        let forecasts = book.ledger.accounts.compactMap { book.forecast(for: $0.id) }
        let toPay = forecasts.flatMap { forecast in
            (forecast.unconfirmed + forecast.days.prefix(60).flatMap(\.occurrences))
                .filter { $0.id.due <= book.today + 7 && !$0.automatic && !$0.isMoneyIn && $0.posting == nil }
        }
        let late = forecasts.flatMap(\.unconfirmed).filter { $0.state == .overdue }
        var seen = Set<OccurrenceID>()
        return toPay.compactMap { occurrence in
            guard seen.insert(occurrence.id).inserted else { return nil }
            let last = max(occurrence.lastDay, occurrence.id.due)
            if occurrence.paid {
                return Entry(occurrence: occurrence, words: "Marked paid. Not out of the account yet", canPay: false, paid: true)
            }
            return Entry(occurrence: occurrence, words: last < book.today ? "Was due \(last.short), not paid" : "Due \(last.short), not paid", canPay: true, paid: false)
        } + late.compactMap { occurrence in
            guard seen.insert(occurrence.id).inserted else { return nil }
            return Entry(occurrence: occurrence, words: "Expected \(occurrence.expected.short), not seen" + (occurrence.isMoneyIn ? ". Not counted" : ""), canPay: false, paid: false)
        }
    }
}
