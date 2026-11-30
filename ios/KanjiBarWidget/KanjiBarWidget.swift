import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Intent

struct NextCardIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Card"
    static var description = IntentDescription("Show the next kanji or vocabulary card.")

    func perform() async throws -> some IntentResult {
        RotationStore.advanceNow()
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConfig.widgetKind)
        return .result()
    }
}

// MARK: - Timeline

struct KanjiTimelineEntry: TimelineEntry {
    let date: Date
    let card: StudyCard?
}

struct KanjiProvider: TimelineProvider {
    private static let sample = StudyCard(level: 5,
                                          mode: .kanji,
                                          headword: "人",
                                          reading: "ひと",
                                          meaning: "person",
                                          example: nil,
                                          compounds: [],
                                          onReadings: ["ジン", "ニン"],
                                          kunReadings: ["ひと"])

    func placeholder(in context: Context) -> KanjiTimelineEntry {
        KanjiTimelineEntry(date: Date(), card: Self.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (KanjiTimelineEntry) -> Void) {
        let card = RotationStore.currentCard() ?? Self.sample
        completion(KanjiTimelineEntry(date: Date(), card: card))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KanjiTimelineEntry>) -> Void) {
        let now = Date()
        let (base, _) = RotationStore.load()
        var state = Rotation.state(at: RotationStore.slot(at: now), from: base)
        var entries: [KanjiTimelineEntry] = []

        // WidgetKit decides when to refresh; providing a full day of entries
        // lets the card rotate at the 15-minute cadence when the system allows.
        for index in 0..<96 {
            let date = now.addingTimeInterval(Double(index) * RotationStore.interval)
            entries.append(KanjiTimelineEntry(date: date, card: Rotation.card(state)))
            state = Rotation.advanced(state)
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Widget

@main
struct KanjiBarWidget: Widget {
    static let kind = SharedConfig.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: KanjiProvider()) { entry in
            KanjiBarWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("KanjiBar")
        .description("JLPT kanji and vocabulary on your Lock Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct KanjiBarWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: KanjiTimelineEntry

    var body: some View {
        if let card = entry.card {
            switch family {
            case .accessoryInline:
                InlineCardView(card: card)
            default:
                LockScreenCardView(card: card) {
                    Button(intent: NextCardIntent()) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .frame(width: 22, height: 18)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Next card")
                }
            }
        } else {
            Text("KanjiBar")
                .font(.caption)
        }
    }
}

/// Full-width, single-line variant for the `accessoryInline` family.
private struct InlineCardView: View {
    let card: StudyCard

    var body: some View {
        Text(card.inlineSummary)
    }
}
