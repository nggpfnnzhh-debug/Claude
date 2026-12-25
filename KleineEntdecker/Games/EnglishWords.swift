import SwiftUI

/// Erste englische Wörter (amerikanisches Englisch) für das Spiel „Englisch“.
///
/// Englische Aufnahmen stehen im Manifest in spitzen Klammern, z. B. „‹red›“. So weiß `Speaker`,
/// wo ein englisches Wort beginnt und endet, auch mitten in einem deutschen Satz:
/// „Rot heißt auf Englisch: ‹red›“.
struct EnglishWord: Hashable {
    enum Category: CaseIterable {
        case color, number, animal, food, body
    }

    let english: String
    let german: String
    let category: Category
    /// Bild für Tiere, Essen und Körper.
    var emoji: String = ""
    /// Zahl (1–10) bzw. Index in `TaskFactory.palette` für Farben.
    var value: Int = 0

    /// Das englische Wort zum Abspielen.
    var spoken: String { EnglishWords.mark(english) }
}

enum EnglishWords {
    static func mark(_ english: String) -> String { "‹\(english)›" }

    static let hello = mark("Hello!")
    static let greatJob = mark("Great job!")

    static let colors: [EnglishWord] = {
        let english = ["red", "blue", "yellow", "green", "orange", "purple", "pink", "brown"]
        return TaskFactory.palette.enumerated().map { index, color in
            EnglishWord(english: english[index], german: color.name, category: .color, value: index)
        }
    }()

    static let numbers: [EnglishWord] = {
        let english = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return english.enumerated().map { index, word in
            EnglishWord(english: word, german: Phrases.numberWords[index + 1].capitalized,
                        category: .number, value: index + 1)
        }
    }()

    static let animals: [EnglishWord] = [
        .init(english: "dog", german: "Hund", category: .animal, emoji: "🐶"),
        .init(english: "cat", german: "Katze", category: .animal, emoji: "🐱"),
        .init(english: "mouse", german: "Maus", category: .animal, emoji: "🐭"),
        .init(english: "bird", german: "Vogel", category: .animal, emoji: "🐦"),
        .init(english: "fish", german: "Fisch", category: .animal, emoji: "🐟"),
        .init(english: "cow", german: "Kuh", category: .animal, emoji: "🐮"),
        .init(english: "pig", german: "Schwein", category: .animal, emoji: "🐷"),
        .init(english: "horse", german: "Pferd", category: .animal, emoji: "🐴"),
        .init(english: "duck", german: "Ente", category: .animal, emoji: "🦆"),
        .init(english: "lion", german: "Löwe", category: .animal, emoji: "🦁"),
    ]

    static let food: [EnglishWord] = [
        .init(english: "apple", german: "Apfel", category: .food, emoji: "🍎"),
        .init(english: "banana", german: "Banane", category: .food, emoji: "🍌"),
        .init(english: "carrot", german: "Karotte", category: .food, emoji: "🥕"),
        .init(english: "bread", german: "Brot", category: .food, emoji: "🍞"),
        .init(english: "milk", german: "Milch", category: .food, emoji: "🥛"),
        .init(english: "egg", german: "Ei", category: .food, emoji: "🥚"),
        .init(english: "cheese", german: "Käse", category: .food, emoji: "🧀"),
        .init(english: "cookie", german: "Keks", category: .food, emoji: "🍪"),
    ]

    static let body: [EnglishWord] = [
        .init(english: "nose", german: "Nase", category: .body, emoji: "👃"),
        .init(english: "ear", german: "Ohr", category: .body, emoji: "👂"),
        .init(english: "eye", german: "Auge", category: .body, emoji: "👁️"),
        .init(english: "mouth", german: "Mund", category: .body, emoji: "👄"),
        .init(english: "hand", german: "Hand", category: .body, emoji: "✋"),
        .init(english: "foot", german: "Fuß", category: .body, emoji: "🦶"),
    ]

    static var all: [EnglishWord] { colors + numbers + animals + food + body }

    /// Wörter je Stufe und Zahl der Bilder zur Auswahl.
    static func pool(level: Int) -> [EnglishWord] {
        switch level {
        case 0: return colors
        case 1: return colors + Array(numbers.prefix(5))
        case 2: return animals + food + numbers
        default: return all
        }
    }

    static func optionCount(level: Int) -> Int {
        switch level {
        case 0: return 2
        case 1, 2: return 3
        default: return 4
        }
    }

    // MARK: - Sätze

    static let intro = "Huhus Freundin aus Amerika sagt dir Wörter auf Englisch."
    static let listen = "Hör gut zu!"
    static let question = "Welches Bild ist das?"
    static let listenAgain = "Hör noch mal:"
    static let thatIs = "Das heißt auf Englisch:"

    static func meaning(_ word: EnglishWord) -> String { "\(word.german) heißt auf Englisch:" }

    /// Alle Texte, die das Spiel sprechen kann (für `VoiceCoverageTests`).
    static var allTexts: [String] {
        [hello, greatJob, intro, listen, question, listenAgain, thatIs]
            + all.flatMap { [$0.spoken, meaning($0)] }
    }

    // MARK: - Wörter zum Wiederholen

    private static let missedKey = "englishMissedWords"

    /// Wörter, die beim ersten Versuch nicht geklappt haben – kommen in den nächsten Runden öfter dran.
    static var missed: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: missedKey) ?? []) }
        set { UserDefaults.standard.set(Array(newValue).sorted(), forKey: missedKey) }
    }

    /// Das gesuchte Wort einer Aufgabe steht als letztes ‹…› in der Anweisung.
    static func target(of task: QuizTask) -> String? {
        guard let start = task.instruction.lastIndex(of: "‹"),
              let end = task.instruction.lastIndex(of: "›"), start < end else { return nil }
        return String(task.instruction[task.instruction.index(after: start)..<end])
    }

    static func noteResult(of task: QuizTask, firstTry: Bool) {
        guard let word = target(of: task) else { return }
        if firstTry { missed.remove(word) } else { missed.insert(word) }
    }

    static func resetProgress() {
        UserDefaults.standard.removeObject(forKey: missedKey)
    }
}

extension TaskFactory {
    static func englishTasks(level: Int) -> [QuizTask] {
        let pool = EnglishWords.pool(level: level)
        let missed = EnglishWords.missed
        // Verpasste Wörter stehen doppelt im Topf und kommen so häufiger dran.
        let weighted = pool + pool.filter { missed.contains($0.english) }
        var targets: [EnglishWord] = []
        while targets.count < tasksPerRound {
            guard let word = weighted.randomElement() else { break }
            if !targets.contains(word) { targets.append(word) }
        }
        let symbol = colorSymbols.randomElement() ?? "circle.fill"
        return targets.enumerated().map { index, target in
            // Auswahl aus derselben Gruppe, damit das Kind wirklich zuhören muss.
            let sameGroup = pool.filter { $0.category == target.category && $0 != target }
            let others = sameGroup.shuffled().prefix(EnglishWords.optionCount(level: level) - 1)
            let choices = ([target] + others).shuffled().map { option in
                Choice(
                    content: englishContent(option, symbol: symbol),
                    isCorrect: option == target,
                    spokenName: option.german,
                    wrongFeedback: "\(EnglishWords.thatIs) \(option.spoken) \(EnglishWords.listenAgain) \(target.spoken)"
                )
            }
            let instruction = index == 0
                ? "\(EnglishWords.hello) \(EnglishWords.intro) \(EnglishWords.listen) \(EnglishWords.question) \(target.spoken)"
                : "\(EnglishWords.listen) \(target.spoken)"
            var feedback = "\(EnglishWords.meaning(target)) \(target.spoken)"
            if index == tasksPerRound - 1 { feedback += " \(EnglishWords.greatJob)" }
            return QuizTask(
                prompt: .listen(target.spoken),
                instruction: instruction,
                choices: choices,
                correctFeedback: feedback
            )
        }
    }

    private static func englishContent(_ word: EnglishWord, symbol: String) -> ChoiceContent {
        switch word.category {
        case .color: return .color(palette[word.value].color, symbol: symbol)
        case .number: return .numberDots(word.value)
        case .animal, .food, .body: return .emoji(word.emoji)
        }
    }
}
