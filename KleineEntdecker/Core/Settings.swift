import Foundation

enum SettingsKey {
    static let speechEnabled = "speechEnabled"
    static let breakMinutes = "breakMinutes"
    static let childName = "childName"
    static let childAdjective = "childAdjective"
    static let childEmoji = "childEmoji"
    static let didAskNickname = "didAskNickname"
    static let seasonalThemes = "seasonalThemes"
    static let parentAreaVisits = "parentAreaVisits"
    static let reviewRequestedVersion = "reviewRequestedVersion"
}

/// Wann im Elternbereich nach einer Bewertung gefragt wird: nie beim ersten Öffnen, erst wenn die Familie
/// die App eine Weile nutzt – und höchstens einmal pro Version. Gefragt wird mit Apples eigenem
/// Bewertungsfenster (eigene Bewertungs-Popups erlaubt Apple nicht); Apple zeigt es höchstens dreimal im Jahr.
enum ReviewPrompt {
    static let minimumVisits = 3
    static let minimumStars = 5

    static func shouldAsk(visits: Int, stars: Int, lastAskedVersion: String?, currentVersion: String) -> Bool {
        visits >= minimumVisits && stars >= minimumStars && lastAskedVersion != currentVersion
    }
}

enum SettingsDefault {
    /// Kurze Einheiten sind in diesem Alter ideal – die Pausen-Erinnerung ist daher standardmäßig an.
    static let breakMinutes = 15
}
