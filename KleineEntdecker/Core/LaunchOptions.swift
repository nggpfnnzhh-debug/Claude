import Foundation

/// Startparameter für automatisch erzeugte App-Store-Screenshots,
/// z. B. `-screenshot counting` öffnet direkt das Zählspiel.
enum LaunchOptions {
    static var screenshotScreen: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-screenshot"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return arguments[index + 1]
    }

    /// `-season autumn` oder `-season halloween` – nur für Vorschaubilder.
    static var screenshotSeason: Seasonal? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-season"), arguments.indices.contains(index + 1) else {
            return nil
        }
        let value = arguments[index + 1]
        if let festival = Seasonal.Festival(rawValue: value) {
            return Seasonal(
                season: festival == .halloween ? .autumn : .winter,
                festival: festival,
                isFestivalDay: true,
                adventCandles: festival == .advent || festival == .nikolaus ? 2 : 0
            )
        }
        return Seasonal.Season(rawValue: value).map { Seasonal(season: $0) }
    }

    static var screenshotGame: Game? {
        screenshotScreen.flatMap(Game.init(rawValue:))
    }

    /// Zeigt auf dem Startbildschirm ein paar gesammelte Sterne, damit die Screenshots lebendig wirken.
    static func prepareScreenshotModeIfNeeded() {
        guard screenshotScreen != nil else { return }
        let demoStars = ["counting": 4, "colors": 3, "shapes": 2, "letters": 3, "patterns": 1, "memory": 2,
                         "moreLess": 1, "syllables": 2, "rhymes": 1, "clock": 1, "buildNumbers": 1]
        UserDefaults.standard.set(demoStars, forKey: "starsByGame")
        // Etwas fortgeschrittenere Aufgaben wirken auf Screenshots anschaulicher.
        UserDefaults.standard.set(["counting": 1, "clock": 1, "syllables": 1, "buildNumbers": 2, "positions": 1, "story": 2, "moreLess": 1, "blocks": 5], forKey: "levelsByGame")
        UserDefaults.standard.set(0, forKey: SettingsKey.breakMinutes)
        UserDefaults.standard.set("Biene", forKey: SettingsKey.childName)
        UserDefaults.standard.set("Kleine", forKey: SettingsKey.childAdjective)
        UserDefaults.standard.set("🐝", forKey: SettingsKey.childEmoji)
        // Store-Screenshots sollen das ganze Jahr passen.
        UserDefaults.standard.set(screenshotSeason != nil, forKey: SettingsKey.seasonalThemes)
        Seasonal.override = screenshotSeason
        if screenshotScreen == "adventCalendar" {
            // Vorschau: Nikolaustag, die ersten fünf Türchen sind schon offen.
            AdventCalendar.dayOverride = 6
            (1...5).forEach { AdventCalendar.markOpened($0) }
        }
    }
}
