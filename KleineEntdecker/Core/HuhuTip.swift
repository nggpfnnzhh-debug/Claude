import Foundation

/// „Huhus Tipp“: Einmal am Tag empfiehlt Huhu ein Spiel – bevorzugt eines, das länger nicht gespielt
/// wurde oder bei dem Üben gerade guttut. Das Kind darf trotzdem frei wählen.
enum HuhuTip {
    static let intro = "Huhu hat einen Tipp für dich!"
    static let thanks = "Danke, dass du meinen Tipp ausprobiert hast!"

    private static let dateKey = "huhuTipDate"
    private static let gameKey = "huhuTipGame"
    private static let doneKey = "huhuTipDone"

    static func suggestion(for game: Game) -> String {
        switch game {
        case .counting: return "Wie wär's mit Zählen?"
        case .colors: return "Wie wär's mit Farben?"
        case .shapes: return "Wie wär's mit Formen?"
        case .letters: return "Wie wär's mit Buchstaben?"
        case .patterns: return "Wie wär's mit Mustern?"
        case .memory: return "Wie wär's mit Memory?"
        case .blocks: return "Wie wär's mit Bausteinen?"
        case .moreLess: return "Wie wär's mit Mehr oder weniger?"
        case .missingNumber: return "Wie wär's mit der fehlenden Zahl?"
        case .buildNumbers: return "Wie wär's mit Zahlen bauen?"
        case .clock: return "Wie wär's mit der Uhr?"
        case .positions: return "Wie wär's mit Oben, unten, neben?"
        case .syllables: return "Wie wär's mit Silben klatschen?"
        case .rhymes: return "Wie wär's mit Reimen?"
        case .story: return "Wie wär's mit Bildergeschichten?"
        case .english: return "Wie wär's mit Englisch?"
        }
    }

    /// Bewertung: Je länger nicht gespielt, desto eher; Spiele mit Übungsbedarf bekommen einen Bonus.
    static func score(_ game: Game, progress: ProgressStore, now: Date) -> Double {
        let days = progress.lastPlayed(game).map { now.timeIntervalSince($0) / 86_400 } ?? 30
        return min(days, 30) + (progress.needsPractice(game) ? 5 : 0)
    }

    static func choose(progress: ProgressStore, now: Date = Date()) -> Game {
        let candidates = Game.allCases.filter { $0 != progress.mostRecentGame }
        let best = candidates.map { score($0, progress: progress, now: now) }.max() ?? 0
        return candidates.filter { score($0, progress: progress, now: now) >= best - 0.5 }.randomElement() ?? .counting
    }

    /// Der Tipp für heute – `nil`, wenn er heute schon ausprobiert wurde.
    static func today(progress: ProgressStore, defaults: UserDefaults = .standard, now: Date = Date(),
                      calendar: Calendar = .current) -> Game? {
        let stored = defaults.object(forKey: dateKey) as? Date
        if let stored, calendar.isDate(stored, inSameDayAs: now),
           let raw = defaults.string(forKey: gameKey), let game = Game(rawValue: raw) {
            return defaults.bool(forKey: doneKey) ? nil : game
        }
        let game = choose(progress: progress, now: now)
        defaults.set(now, forKey: dateKey)
        defaults.set(game.rawValue, forKey: gameKey)
        defaults.set(false, forKey: doneKey)
        return game
    }

    /// Das Kind hat den Tipp angenommen und eine Runde geschafft.
    static func markDone(defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: doneKey)
    }

    /// Wird beim Öffnen eines Spiels gesetzt; die Abschlussfeier bedankt sich dann.
    static var playingTip = false
}
