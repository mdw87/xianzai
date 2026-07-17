//
//  XianZaiWidget.swift
//  XianZaiWidgetExtension
//
//  Shows the current time in Chinese characters and pinyin.
//

import WidgetKit
import SwiftUI

@main
struct XianZaiWidgetBundle: WidgetBundle {
    var body: some Widget {
        XianZaiWidget()
    }
}

struct TimeEntry: TimelineEntry {
    let date: Date
    let time: ChineseTime
    var sunrise: Double = 6
    var sunset: Double = 18
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> TimeEntry {
        entry(for: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (TimeEntry) -> Void) {
        completion(entry(for: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimeEntry>) -> Void) {
        // One entry per minute for the next hour, then ask for a new timeline.
        let calendar = Calendar.current
        let now = Date.now
        let start = calendar.dateInterval(of: .minute, for: now)?.start ?? now
        var entries: [TimeEntry] = []
        for offset in 0..<60 {
            if let date = calendar.date(byAdding: .minute, value: offset, to: start) {
                entries.append(entry(for: date))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(for date: Date) -> TimeEntry {
        let sun = sunHours(for: date)
        return TimeEntry(date: date, time: ChineseTime(date: date),
                         sunrise: sun.sunrise, sunset: sun.sunset)
    }

    // Real sunrise/sunset when the app has stored a location; 6/18 otherwise.
    private func sunHours(for date: Date) -> (sunrise: Double, sunset: Double) {
        guard let coordinate = AppGroup.storedCoordinate() else { return (6, 18) }
        let times = SunTimes(date: date, latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard times.sunset > times.sunrise + 0.5 else { return (6, 18) }
        return (times.sunrise, times.sunset)
    }
}

struct XianZaiWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: TimeEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(entry.time.characters)
                .containerBackground(.fill.tertiary, for: .widget)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.time.pinyin)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                Text(entry.time.characters)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(.fill.tertiary, for: .widget)
        default:
            // Ink-dark text on the pale daytime sky, white after dark.
            let daylight = Sky.isFullDaylight(at: Sky.hourFraction(of: entry.date),
                                              sunrise: entry.sunrise, sunset: entry.sunset)
            let primary: Color = daylight ? Color(red: 0.16, green: 0.18, blue: 0.24) : .white
            VStack(spacing: 6) {
                Text(entry.time.pinyin)
                    .font(.caption)
                    .foregroundStyle(primary.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                Text(entry.time.characters)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                Text(entry.date, style: .time)
                    .font(.caption2)
                    .foregroundStyle(primary.opacity(0.65))
            }
            .shadow(color: daylight ? .white.opacity(0.6) : .black.opacity(0.45), radius: 2, y: 1)
            .containerBackground(for: .widget) {
                VillageScene(date: entry.date, sunrise: entry.sunrise, sunset: entry.sunset)
            }
        }
    }
}

struct XianZaiWidget: Widget {
    let kind: String = "XianZaiWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            XianZaiWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("现在 XianZai")
        .description("The current time in Chinese characters and pinyin.")
        .supportedFamilies([.accessoryInline, .accessoryRectangular, .systemSmall, .systemMedium])
    }
}

#Preview(as: .accessoryRectangular) {
    XianZaiWidget()
} timeline: {
    TimeEntry(date: .now, time: ChineseTime(hour: 14, minute: 45))
    TimeEntry(date: .now, time: ChineseTime(hour: 9, minute: 5))
}

#Preview(as: .systemSmall) {
    XianZaiWidget()
} timeline: {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    for hour in [6, 9, 12, 15, 18, 21, 0] {
        TimeEntry(
            date: calendar.date(bySettingHour: hour, minute: 30, second: 0, of: today) ?? .now,
            time: ChineseTime(hour: hour, minute: 30)
        )
    }
}
