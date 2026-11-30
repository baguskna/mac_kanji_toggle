import SwiftUI

/// The card layout used by the Lock Screen widget. The trailing accessory is
/// supplied by the widget (interactive Next button) or by the host app preview.
struct LockScreenCardView<Accessory: View>: View {
    let card: StudyCard
    @ViewBuilder var accessory: Accessory

    init(card: StudyCard, @ViewBuilder accessory: () -> Accessory) {
        self.card = card
        self.accessory = accessory()
    }

    private var levelColor: Color {
        switch card.level {
        case 5: return .green
        case 4: return .blue
        default: return .orange
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Text(card.badge)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(levelColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(levelColor.opacity(0.20), in: Capsule())

                Text(card.mode.enLabel)
                    .font(.system(size: 8, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .tracking(0.4)

                Spacer(minLength: 2)

                accessory
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(card.headword)
                    .font(.system(size: 22, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                if card.mode == .kotoba {
                    Text(card.reading)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            if card.mode == .kanji && !card.readingsSummary.isEmpty {
                Text(card.readingsSummary)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }

            Text(card.meaning)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(URL(string: "kanjibar://card"))
    }
}
