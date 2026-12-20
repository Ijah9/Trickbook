import Charts
import SwiftUI
import TrickCore

struct StatisticsView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    private var summary: PracticeSummary {
        PracticeStatistics.summarize(
            history: store.history,
            reviews: store.reviews,
            tricks: store.tricks
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Practice Statistics", systemImage: "chart.bar")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(14)
            Divider()
            ScrollView {
                if summary.totalReviews == 0 {
                    ContentUnavailableView(
                        "No Practice Yet",
                        systemImage: "chart.bar",
                        description: Text("Drill or review a few tricks and your progress will appear here.")
                    )
                    .frame(maxWidth: .infinity, minHeight: 380)
                } else {
                    VStack(alignment: .leading, spacing: 22) {
                        tiles
                        chartCard(title: "Reviews, last 14 days") {
                            Chart(summary.reviewsByDay) { item in
                                BarMark(
                                    x: .value("Day", item.day, unit: .day),
                                    y: .value("Reviews", item.count)
                                )
                                .foregroundStyle(Color.accentColor)
                            }
                            .chartXAxis {
                                AxisMarks(values: .stride(by: .day, count: 2)) { _ in
                                    AxisGridLine()
                                    AxisTick()
                                    AxisValueLabel(format: .dateTime.month(.defaultDigits).day())
                                }
                            }
                            .chartYAxis { AxisMarks(position: .leading) }
                            .frame(height: 150)
                        }
                        chartCard(title: "Due forecast, next 7 days") {
                            Chart(summary.dueForecast) { item in
                                BarMark(
                                    x: .value("Day", item.day, unit: .day),
                                    y: .value("Due", item.count)
                                )
                                .foregroundStyle(Color.orange)
                            }
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisGridLine()
                                    AxisTick()
                                    AxisValueLabel(format: .dateTime.weekday(.abbreviated).day())
                                }
                            }
                            .chartYAxis { AxisMarks(position: .leading) }
                            .frame(height: 130)
                        }
                        categoryProgress
                    }
                    .padding(20)
                }
            }
        }
        .frame(width: 720, height: 650)
    }

    private var tiles: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
            StatTile(value: "\(summary.totalReviews)", title: "Reviews", symbol: "checkmark.circle")
            StatTile(value: "\(summary.uniqueTricks)", title: "Tricks Seen", symbol: "books.vertical")
            StatTile(value: "\(summary.streakDays)d", title: "Streak", symbol: "flame")
            StatTile(value: "\(Int((summary.accuracy * 100).rounded()))%", title: "Recall", symbol: "target")
        }
    }

    private var categoryProgress: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Category Mastery").font(.headline)
                Spacer()
                Text("\(summary.dueNow) due now")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(summary.categories) { category in
                HStack(spacing: 10) {
                    Text(category.name)
                        .lineLimit(1)
                        .frame(width: 170, alignment: .leading)
                    ProgressView(value: category.fraction)
                        .progressViewStyle(.linear)
                    Text("\(category.reviewed)/\(category.total)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 52, alignment: .trailing)
                }
            }
        }
    }

    private func chartCard<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }
}

struct StatTile: View {
    let value: String
    let title: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.accentColor.opacity(0.08))
        )
    }
}
