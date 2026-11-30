import SwiftUI
import WidgetKit

struct PlannerTodayEntry: TimelineEntry {
    let date: Date
    let day: PlannerWidgetSnapshot.Day?
}

struct PlannerTodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlannerTodayEntry {
        PlannerTodayEntry(date: Date(), day: .init(total: 2, tasks: [
            .init(id: "documents", title: "Забрать документы", time: "10:00"),
            .init(id: "groceries", title: "Купить продукты", time: "18:30"),
        ]))
    }

    func getSnapshot(in context: Context, completion: @escaping (PlannerTodayEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        let now = Date()
        completion(PlannerTodayEntry(date: now, day: read()?.day(at: now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlannerTodayEntry>) -> Void) {
        let now = Date()
        let snapshot = read()
        let calendar = snapshot?.calendar ?? Calendar.current
        let start = calendar.startOfDay(for: now)
        var entries = [PlannerTodayEntry(date: now, day: snapshot?.day(at: now))]
        for offset in 1...7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: start),
                  let day = snapshot?.day(at: date) else { break }
            entries.append(PlannerTodayEntry(date: date, day: day))
        }
        let last = entries.last?.date ?? now
        let nextMidnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: last))
        completion(Timeline(entries: entries, policy: .after(nextMidnight ?? now.addingTimeInterval(86_400))))
    }

    private func read() -> PlannerWidgetSnapshot? {
        guard let url = PlannerWidgetSnapshot.fileURL(), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PlannerWidgetSnapshot.self, from: data)
    }
}

struct PlannerTodayView: View {
    let entry: PlannerTodayEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme

    private var limit: Int { family == .systemSmall ? 2 : 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Сегодня")
                .font(.headline)
                .lineLimit(1)
            if let day = entry.day {
                if day.tasks.isEmpty {
                    Text("На сегодня дел нет")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(day.tasks.prefix(limit)) { task in
                        HStack(spacing: 6) {
                            if let time = task.time {
                                Text(time)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text(task.title)
                                .font(.footnote.weight(.medium))
                                .lineLimit(1)
                        }
                        .privacySensitive()
                    }
                    if day.total > limit {
                        Text("Ещё \(day.total - limit)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("Открой Планер, чтобы загрузить дела")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) {
            colorScheme == .dark ? Color(red: 0.13, green: 0.14, blue: 0.12) :
                Color(red: 0.91, green: 0.92, blue: 0.87)
        }
    }
}

@main
struct PlannerTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: PlannerWidgetSnapshot.kind, provider: PlannerTodayProvider()) { entry in
            PlannerTodayView(entry: entry)
        }
        .configurationDisplayName("Сегодня")
        .description("Дела из локального плана на сегодня.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
