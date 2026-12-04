import DoseWiseCore
import SwiftData
import SwiftUI

struct HistoryView: View {
  var medication: Medication?
  @Environment(Preferences.self) private var preferences
  @Query(sort: [SortDescriptor(\DoseEvent.scheduledAt, order: .reverse)])
  private var allDoses: [DoseEvent]

  var body: some View {
    let now = Date.now
    let calendar = Calendar.current
    let records = Adherence.history(
      allDoses
        .filter { medication == nil || $0.medication?.reference == medication?.reference }
        .map(\.record),
      now: now)
    let names = Dictionary(
      allDoses.compactMap { dose in
        dose.medication.map { (dose.notificationID, $0.drugName) }
      },
      uniquingKeysWith: { first, _ in first }
    )
    Group {
      if records.isEmpty {
        ContentUnavailableView(
          "No history yet", systemImage: "clock",
          description: Text("Doses you take or skip will appear here."))
      } else {
        list(records: records, names: names, now: now, calendar: calendar)
      }
    }
    .navigationTitle(
      medication.map { String(localized: "\($0.drugName) history") } ?? String(localized: "History")
    )
  }

  private func list(
    records: [DoseRecord], names: [String: String], now: Date, calendar: Calendar
  ) -> some View {
    List {
      Section("Last 7 days") {
        SummaryRow(
          summary: Adherence.summary(
            records, in: Adherence.lastDays(7, now: now, calendar: calendar), now: now,
            grace: preferences.grace))
      }
      Section("Last 30 days") {
        SummaryRow(
          summary: Adherence.summary(
            records, in: Adherence.lastDays(30, now: now, calendar: calendar), now: now,
            grace: preferences.grace))
      }
      ForEach(
        Adherence.byDay(records, now: now, calendar: calendar, grace: preferences.grace), id: \.day
      ) {
        day in
        Section(day.day.formatted(date: .complete, time: .omitted)) {
          ForEach(
            records.filter { calendar.isDate($0.scheduledAt, inSameDayAs: day.day) }, id: \.id
          ) {
            record in
            let status = Adherence.status(of: record, now: now, grace: preferences.grace)
            HStack {
              VStack(alignment: .leading) {
                if medication == nil {
                  Text(names[record.id] ?? "").font(.headline)
                }
                Text(record.scheduledAt, style: .time)
              }
              Spacer()
              Label(status.label, systemImage: status.systemImage)
                .labelStyle(.decorativeIcon)
                .foregroundStyle(status == .missed ? .orange : .secondary)
            }
            .accessibilityElement(children: .combine)
          }
        }
      }
    }
  }
}

struct SummaryRow: View {
  let summary: AdherenceSummary

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      if let rate = summary.rate {
        Text("Taken \(rate.formatted(.percent.precision(.fractionLength(0)))) of due doses")
          .font(.headline)
      } else {
        Text("No doses due yet").font(.headline)
      }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 16) { counts }
          .fixedSize(horizontal: true, vertical: false)
        VStack(alignment: .leading, spacing: 4) { counts }
      }
      .font(.subheadline)
      .labelStyle(.decorativeIcon)
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder
  private var counts: some View {
    Label("\(summary.taken) taken", systemImage: DoseStatus.taken.systemImage)
    Label("\(summary.skipped) skipped", systemImage: DoseStatus.skipped.systemImage)
    Label("\(summary.missed) missed", systemImage: DoseStatus.missed.systemImage)
  }
}
