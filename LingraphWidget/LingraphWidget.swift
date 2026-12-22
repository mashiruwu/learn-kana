import SwiftUI
import WidgetKit

private typealias D = LingraphDesign

struct KanaEntry: TimelineEntry {
    let date: Date
    let kana: KanaCharacter
}

struct KanaOfTheDayProvider: TimelineProvider {
    func placeholder(in context: Context) -> KanaEntry { KanaEntry(date: .now, kana: KanaCatalog.basic[0]) }

    func getSnapshot(in context: Context, completion: @escaping (KanaEntry) -> Void) {
        completion(KanaEntry(date: .now, kana: KanaCatalog.kanaOfTheDay(for: .now)))
    }

    /// One entry per day for the next week, each starting at midnight.
    func getTimeline(in context: Context, completion: @escaping (Timeline<KanaEntry>) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let entries = (0..<7).compactMap { offset -> KanaEntry? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            return KanaEntry(date: offset == 0 ? .now : day, kana: KanaCatalog.kanaOfTheDay(for: day))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct KanaOfTheDayView: View {
    let entry: KanaEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Text(verbatim: entry.kana.kana).font(.system(size: 26, weight: .semibold, design: .rounded))
                Text(verbatim: entry.kana.romaji).font(.system(size: 11, weight: .bold, design: .rounded))
            }
            .widgetAccentable()
        case .accessoryRectangular:
            HStack(spacing: 8) {
                Text(verbatim: entry.kana.kana).font(.system(size: 34, weight: .semibold, design: .rounded))
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: entry.kana.romaji).font(.headline)
                    if let example = KanaContent.shared.example(for: entry.kana) {
                        Text(verbatim: "\(example.word) · \(example.meaning)").font(.caption).lineLimit(1)
                    }
                }
            }
        case .systemMedium:
            HStack(spacing: 16) {
                glyph
                VStack(alignment: .leading, spacing: 6) {
                    Text("Kana of the day").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
                    if let mnemonic = KanaContent.shared.mnemonic(for: entry.kana) {
                        Text(mnemonic).font(.subheadline).foregroundStyle(D.Colors.label).lineLimit(3).minimumScaleFactor(0.85)
                    }
                    if let example = KanaContent.shared.example(for: entry.kana) {
                        Text(verbatim: "\(example.word) · \(example.romaji) · \(example.meaning)")
                            .font(.caption.weight(.semibold)).foregroundStyle(D.Colors.primary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
        default:
            VStack(alignment: .leading, spacing: 4) {
                Text("Kana of the day").font(.caption2.weight(.bold)).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                glyph.frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
        }
    }

    private var glyph: some View {
        VStack(spacing: 0) {
            Text(verbatim: entry.kana.kana).font(.system(size: 58, weight: .medium, design: .rounded)).foregroundStyle(D.Colors.label)
            Text(verbatim: entry.kana.romaji).font(.headline.weight(.bold)).foregroundStyle(D.Colors.labelSecondary)
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(D.Illustration.tint(for: entry.kana.id, large: true), in: RoundedRectangle(cornerRadius: D.Radius.card, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(entry.kana.kana), \(entry.kana.romaji)"))
    }
}

struct KanaOfTheDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "KanaOfTheDay", provider: KanaOfTheDayProvider()) { entry in
            KanaOfTheDayView(entry: entry)
                .containerBackground(D.Colors.surface, for: .widget)
                .widgetURL(KanaLink.url(for: entry.kana.kana))
        }
        .configurationDisplayName("Kana of the day")
        .description("A new kana every day, with its sound hint and an example word.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

@main
struct LingraphWidgetBundle: WidgetBundle {
    var body: some Widget { KanaOfTheDayWidget() }
}

#Preview(as: .systemMedium) { KanaOfTheDayWidget() } timeline: { KanaEntry(date: .now, kana: KanaCatalog.basic[24]) }
