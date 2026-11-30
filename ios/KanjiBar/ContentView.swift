import SwiftUI
import Combine
import WidgetKit

final class StudyModel: ObservableObject {
    @Published private(set) var state: RotationState

    init() {
        state = RotationStore.load().state
    }

    var card: StudyCard? { Rotation.card(state) }
    var level: Int { state.level }
    var mode: StudyMode { state.mode }

    func next() {
        state = Rotation.advanced(state)
        RotationStore.save(state)
        reloadWidget()
    }

    /// Auto-advance used while the app is open. Widget reloads are rate limited,
    /// so the widget catches up when the app goes to the background.
    func tick() {
        state = Rotation.advanced(state)
        RotationStore.save(state)
    }

    func setLevel(_ level: Int) {
        guard let index = DeckStore.levels.firstIndex(of: level) else { return }
        state.levelIndex = index
        RotationStore.save(state)
        reloadWidget()
    }

    func toggleMode() {
        state.modeIndex = state.mode == .kanji ? 1 : 0
        RotationStore.save(state)
        reloadWidget()
    }

    func reloadWidget() {
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConfig.widgetKind)
    }
}

struct ContentView: View {
    @StateObject private var model = StudyModel()
    @State private var autoAdvance = true
    @Environment(\.scenePhase) private var scenePhase

    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    cardView
                    widgetPreview
                    controls
                    widgetHelp
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("KanjiBar")
            .onReceive(timer) { _ in
                if autoAdvance {
                    model.tick()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    model.reloadWidget()
                }
            }
        }
    }

    private var cardView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(model.card?.badge ?? "N?")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(levelColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(levelColor.opacity(0.18), in: Capsule())

                Text(model.mode.enLabel)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)

                Spacer()
            }

            if let card = model.card {
                Text(card.headword)
                    .font(.system(size: 64, weight: .bold))
                    .minimumScaleFactor(0.55)
                    .lineLimit(1)

                if card.mode == .kanji {
                    VStack(alignment: .leading, spacing: 4) {
                        if !card.onReadings.isEmpty {
                            readingRow("音", card.onReadings)
                        }
                        if !card.kunReadings.isEmpty {
                            readingRow("訓", card.kunReadings)
                        }
                    }
                } else {
                    Text(card.reading)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                Text(card.meaning)
                    .font(.title3)
                    .foregroundStyle(.primary)

                if let example = card.example {
                    Divider().padding(.vertical, 2)
                    Text(example.jp)
                        .font(.body)
                    Text(example.kana)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(example.en)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                if !card.compounds.isEmpty {
                    Divider().padding(.vertical, 2)
                    ForEach(card.compounds.prefix(3)) { compound in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(compound.word)
                                .font(.callout.weight(.medium))
                            Text(compound.kana)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(compound.meaning)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 24))
    }

    private var widgetPreview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Lock Screen preview")
                .font(.headline)

            ZStack {
                LinearGradient(colors: [
                    Color(red: 0.10, green: 0.16, blue: 0.30),
                    Color(red: 0.30, green: 0.10, blue: 0.20)
                ], startPoint: .topLeading, endPoint: .bottomTrailing)

                if let card = model.card {
                    LockScreenCardView(card: card) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .frame(width: 22, height: 18)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial,
                                in: RoundedRectangle(cornerRadius: 16))
                    .padding(12)
                }
            }
            .frame(height: 108)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .environment(\.colorScheme, .dark)

            Text("This is the exact widget layout. Add it from the Lock Screen editor.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func readingRow(_ label: String, _ readings: [String]) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
            Text(readings.joined(separator: "、"))
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Button {
                    model.next()
                } label: {
                    Label("Next", systemImage: "chevron.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    model.toggleMode()
                } label: {
                    Label(model.mode.jpLabel, systemImage: "arrow.left.arrow.right")
                }
                .buttonStyle(.bordered)
            }

            Picker("Level", selection: Binding(get: { model.level },
                                              set: { model.setLevel($0) })) {
                ForEach(DeckStore.levels, id: \.self) { level in
                    Text("N\(level)").tag(level)
                }
            }
            .pickerStyle(.segmented)

            Toggle("Auto-advance every 5 seconds", isOn: $autoAdvance)
        }
    }

    private var widgetHelp: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Lock Screen widget")
                .font(.headline)
            Text("Long-press your Lock Screen → Customize → Add Widget → KanjiBar. The widget rotates about every 15 minutes and has a Next button.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 18))
    }

    private var levelColor: Color {
        switch model.level {
        case 5: return .green
        case 4: return .blue
        default: return .orange
        }
    }
}
