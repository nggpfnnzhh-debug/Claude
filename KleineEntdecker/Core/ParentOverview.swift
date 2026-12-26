import Foundation

/// Logik für den Elternbereich: Überblick, Lernstand pro Spiel und wann der Adventskalender auftaucht.
enum ParentOverview {
    /// „heute“, „gestern“, „vor 3 Tagen“ oder „noch nie“.
    static func playedText(_ date: Date?, now: Date = Date(), calendar: Calendar = .current) -> String {
        guard let date else { return "noch nie" }
        if calendar.isDate(date, inSameDayAs: now) { return "heute" }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        if days == 1 { return "gestern" }
        return "vor \(days) Tagen"
    }

    /// Spiele, die heute geöffnet wurden – das zuletzt gespielte zuerst.
    static func playedToday(_ progress: ProgressStore, now: Date = Date(), calendar: Calendar = .current) -> [Game] {
        Game.allCases
            .filter { progress.lastPlayed($0).map { calendar.isDate($0, inSameDayAs: now) } ?? false }
            .sorted { (progress.lastPlayed($0) ?? .distantPast) > (progress.lastPlayed($1) ?? .distantPast) }
    }

    /// Alle Spiele, das zuletzt gespielte oben; nie gespielte in der Reihenfolge des Startbildschirms.
    static func gamesByLastPlayed(_ progress: ProgressStore) -> [Game] {
        let order = Dictionary(uniqueKeysWithValues: Game.allCases.enumerated().map { ($1, $0) })
        return Game.allCases.sorted { a, b in
            let da = progress.lastPlayed(a) ?? .distantPast
            let db = progress.lastPlayed(b) ?? .distantPast
            return da != db ? da > db : order[a]! < order[b]!
        }
    }

    /// Spiele, bei denen gemeinsames Üben gerade besonders hilft.
    static func practiceGames(_ progress: ProgressStore) -> [Game] {
        progress.gamesForTips().filter(progress.needsPractice)
    }

    /// „Stufe 2 von 4“ – für Eltern ab 1 gezählt.
    static func levelText(_ game: Game, progress: ProgressStore) -> String {
        "Stufe \(progress.level(for: game) + 1) von \(game.maxLevel + 1)"
    }

    /// „7 von 10 Aufgaben“ beim ersten Versuch richtig – `nil`, solange zu wenig gespielt wurde.
    static func firstTryText(_ game: Game, progress: ProgressStore) -> String? {
        guard let rate = progress.firstTryRate(for: game) else { return nil }
        return "\(Int((rate * 10).rounded())) von 10 Aufgaben"
    }

    /// Die Adventskalender-Einstellungen gibt es vom 20. November bis zum 26. Dezember.
    static func showsAdventCalendar(at date: Date = Date(), calendar: Calendar = .current) -> Bool {
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return (month == 11 && day >= 20) || (month == 12 && day <= 26) || AdventCalendar.dayOverride != nil
    }
}
