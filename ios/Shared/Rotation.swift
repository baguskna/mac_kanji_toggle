import Foundation

// MARK: - Rotation state

/// The widget walks the same sequence as the macOS menu bar:
/// N5 kanji -> N5 kotoba -> N4 kanji -> N4 kotoba -> N3 kanji -> N3 kotoba.
struct RotationState: Codable, Equatable {
    var levelIndex: Int
    var modeIndex: Int
    var indices: [String: Int]

    static let initial = RotationState(levelIndex: 0, modeIndex: 0, indices: [:])

    var level: Int {
        let levels = DeckStore.levels
        guard !levels.isEmpty else { return 5 }
        return levels[((levelIndex % levels.count) + levels.count) % levels.count]
    }

    var mode: StudyMode {
        let modes = StudyMode.allCases
        return modes[((modeIndex % modes.count) + modes.count) % modes.count]
    }

    func index(level: Int, mode: StudyMode) -> Int {
        indices[RotationState.key(level: level, mode: mode)] ?? 0
    }

    mutating func setIndex(_ value: Int, level: Int, mode: StudyMode) {
        indices[RotationState.key(level: level, mode: mode)] = value
    }

    static func key(level: Int, mode: StudyMode) -> String {
        "\(level):\(mode.rawValue)"
    }
}

// MARK: - Sequence

enum Rotation {
    static func card(_ state: RotationState) -> StudyCard? {
        DeckStore.shared.card(level: state.level,
                              mode: state.mode,
                              index: state.index(level: state.level, mode: state.mode))
    }

    /// Advance the deck that is about to be shown, then move to it. This is the
    /// same behavior as `tickAutoSwitch` in the macOS app.
    static func advanced(_ state: RotationState) -> RotationState {
        var next = state
        if next.mode == .kanji {
            next.modeIndex = 1
            let level = next.level
            let count = max(1, DeckStore.shared.count(level: level, mode: .kotoba))
            next.setIndex((next.index(level: level, mode: .kotoba) + 1) % count,
                          level: level,
                          mode: .kotoba)
        } else {
            next.levelIndex = (next.levelIndex + 1) % DeckStore.levels.count
            next.modeIndex = 0
            let level = next.level
            let count = max(1, DeckStore.shared.count(level: level, mode: .kanji))
            next.setIndex((next.index(level: level, mode: .kanji) + 1) % count,
                          level: level,
                          mode: .kanji)
        }
        return next
    }

    /// Return the card `step` slots after `base`. Step counts are clamped so a
    /// timeline that has not been rebuilt for a very long time still resolves.
    static func state(at step: Int, from base: RotationState) -> RotationState {
        var state = base
        let steps = min(max(0, step), 100_000)
        for _ in 0..<steps {
            state = advanced(state)
        }
        return state
    }

    static func card(at step: Int, from base: RotationState) -> StudyCard? {
        card(state(at: step, from: base))
    }
}

// MARK: - Shared widget state

enum RotationStore {
    /// Lock Screen widgets advance on WidgetKit's schedule; the platform does
    /// not allow a 5-second timer. 15 minutes is the practical cadence.
    static let interval: TimeInterval = 15 * 60

    private static let stateKey = "kanjiBar.rotation.state"
    private static let dateKey = "kanjiBar.rotation.date"

    static func load() -> (state: RotationState, date: Date) {
        let defaults = SharedConfig.defaults
        let state: RotationState
        if let data = defaults.data(forKey: stateKey),
           let decoded = try? JSONDecoder().decode(RotationState.self, from: data) {
            state = decoded
        } else {
            state = .initial
        }
        let date = defaults.object(forKey: dateKey) as? Date ?? Date()
        return (state, date)
    }

    static func save(_ state: RotationState, date: Date = Date()) {
        let defaults = SharedConfig.defaults
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: stateKey)
            defaults.set(date, forKey: dateKey)
        }
    }

    static func slot(at date: Date = Date()) -> Int {
        let (_, baseDate) = load()
        return Int(max(0, date.timeIntervalSince(baseDate)) / interval)
    }

    static func currentCard() -> StudyCard? {
        let (base, _) = load()
        return Rotation.card(at: slot(), from: base)
    }

    /// Advance exactly one card from the current moment and rebase the timeline.
    @discardableResult
    static func advanceNow() -> StudyCard? {
        let (base, _) = load()
        let current = Rotation.state(at: slot(), from: base)
        let next = Rotation.advanced(current)
        save(next, date: Date())
        return Rotation.card(next)
    }
}
