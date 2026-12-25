import SwiftUI

enum ShapeKind: String, CaseIterable {
    case circle, square, triangle, rectangle, star, heart, oval

    /// Für Einsteiger: gut unterscheidbare Formen.
    static let basic: [ShapeKind] = [.circle, .square, .triangle, .star, .heart]

    var name: String {
        switch self {
        case .circle: return "Kreis"
        case .square: return "Quadrat"
        case .triangle: return "Dreieck"
        case .rectangle: return "Rechteck"
        case .star: return "Stern"
        case .heart: return "Herz"
        case .oval: return "Oval"
        }
    }

    /// Formen, die man leicht verwechselt – für die höchsten Stufen.
    var similar: [ShapeKind] {
        switch self {
        case .circle: return [.oval, .heart, .square]
        case .oval: return [.circle, .rectangle, .heart]
        case .square: return [.rectangle, .circle, .triangle]
        case .rectangle: return [.square, .oval, .triangle]
        case .triangle: return [.star, .heart, .square]
        case .star: return [.triangle, .heart, .circle]
        case .heart: return [.circle, .star, .triangle]
        }
    }

    var article: String {
        switch self {
        case .circle, .star: return "der"
        default: return "das"
        }
    }
}

struct NamedColor: Hashable {
    let name: String
    let color: Color
}

enum ChoiceContent: Hashable {
    case number(Int)
    case color(Color, symbol: String)
    case shape(ShapeKind, Color, rotation: Double = 0)
    case emoji(String)
    /// Eine Gruppe gleicher Bilder (Mehr oder weniger?).
    /// `spread`: groß und weit verteilt (Täuschbild). `variant` unterscheidet zwei gleich große Gruppen.
    case group(String, count: Int, spread: Bool = false, variant: Int = 0)
    /// Antwort „gleich viele“ (Mehr oder weniger?).
    case same
    /// Anzahl Klatscher (Silben klatschen).
    case claps(Int)
    /// Analoge Uhr (Uhr lesen).
    case clock(hour: Int, minute: Int)
    /// Tier an einer Stelle beim Tisch (Oben, unten, neben, hinter).
    case scene(animal: String, position: SpatialPosition, tablecloth: Bool = false)
    /// Ziffer mit passend vielen Punkten (Englisch: Zahlen).
    case numberDots(Int)
}

/// Raum-Lage-Begriffe, von leicht (auf/unter) bis schwer (vor/hinter).
enum SpatialPosition: String, CaseIterable {
    case on, under, beside, inFront, behind, left, right

    /// „auf dem Tisch“ usw.
    var phrase: String {
        switch self {
        case .on: return "auf dem Tisch"
        case .under: return "unter dem Tisch"
        case .beside: return "neben dem Tisch"
        case .inFront: return "vor dem Tisch"
        case .behind: return "hinter dem Tisch"
        case .left: return "links neben dem Tisch"
        case .right: return "rechts neben dem Tisch"
        }
    }

    /// Vor und hinter brauchen eine Tischdecke bis zum Boden – sonst wäre „vor“ kaum von „unter“ zu unterscheiden.
    var needsTablecloth: Bool { self == .inFront || self == .behind }
}

struct Choice: Identifiable, Hashable {
    let id = UUID()
    let content: ChoiceContent
    let isCorrect: Bool
    /// Für VoiceOver.
    let spokenName: String
    /// Wird bei falscher Antwort vorgelesen – erklärend statt bestrafend.
    let wrongFeedback: String
}

enum Prompt: Hashable {
    case objects(emoji: String, count: Int)
    /// Großer Buchstabe; beim Antippen wird `sound` vorgelesen (z. B. „Hör mal: M, M, Mama.“).
    case letter(String, sound: String)
    case sequence([String])
    /// Ein Bild, das beim Antippen in Silben vorgelesen wird.
    case word(emoji: String, syllables: String)
    /// Zahlenreihe mit Lücke (`nil`).
    case numberLine([Int?])
    /// Großer Lautsprecher-Knopf: spielt das (englische) Wort erneut ab.
    case listen(String)
    case empty
}

struct QuizTask: Identifiable {
    let id = UUID()
    let prompt: Prompt
    let instruction: String
    let choices: [Choice]
    /// Wird nach dem Lob gesprochen (das Lob wählt die App je nach Verlauf).
    let correctFeedback: String
}
