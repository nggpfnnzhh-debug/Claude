import SwiftUI

enum Game: String, CaseIterable, Identifiable {
    case counting, colors, shapes, letters, patterns, memory, blocks, english
    case moreLess, missingNumber, buildNumbers, clock, positions, syllables, rhymes, story

    var id: String { rawValue }

    static var basics: [Game] { allCases.filter { !$0.isPreschool } }
    static var preschool: [Game] { allCases.filter(\.isPreschool) }

    /// Vorschulspiele (ca. 5–6 Jahre) stehen auf dem Startbildschirm in einem eigenen Bereich.
    var isPreschool: Bool {
        switch self {
        case .moreLess, .missingNumber, .buildNumbers, .clock, .positions, .syllables, .rhymes, .story: return true
        default: return false
        }
    }

    /// Höchste Schwierigkeitsstufe (0 = leicht). Die App passt die Stufe automatisch an.
    var maxLevel: Int {
        // Bausteine wachsen länger mit: von 2 Steinen bis 6 Steine mit sich berührenden Lücken.
        switch self {
        case .blocks: return BlockPuzzles.levels.count - 1
        case .patterns: return TaskFactory.patternUnits.count - 1
        case .memory: return MemoryGameView.pairCounts.count - 1
        case .shapes: return 4
        case .missingNumber: return TaskFactory.missingNumberLimits.count - 1
        case .counting: return TaskFactory.countingLimits.count - 1
        case .colors, .letters, .moreLess: return 3
        case .english: return 3
        case .positions: return TaskFactory.positionLevels.count - 1
        default: return 2
        }
    }

    var title: String {
        switch self {
        case .counting: return "Zählen"
        case .colors: return "Farben"
        case .shapes: return "Formen"
        case .letters: return "Buchstaben"
        case .patterns: return "Muster"
        case .memory: return "Memory"
        case .blocks: return "Bausteine"
        case .moreLess: return "Mehr oder weniger?"
        case .syllables: return "Silben klatschen"
        case .rhymes: return "Reime finden"
        case .clock: return "Uhr lesen"
        case .buildNumbers: return "Zahlen bauen"
        case .missingNumber: return "Welche Zahl fehlt?"
        case .positions: return "Oben, unten, neben"
        case .story: return "Bilder\u{00AD}geschichten"
        case .english: return "Englisch"
        }
    }

    var icon: String {
        switch self {
        case .counting: return "🐞"
        case .colors: return "🎨"
        case .shapes: return "🔺"
        case .letters: return "🔤"
        case .patterns: return "🧩"
        case .memory: return "🃏"
        case .blocks: return "🧱"
        case .moreLess: return "⚖️"
        case .syllables: return "👏"
        case .rhymes: return "🎵"
        case .clock: return "🕒"
        case .buildNumbers: return "🔢"
        case .missingNumber: return "🪜"
        case .positions: return "📦"
        case .story: return "📖"
        case .english: return "🇺🇸"
        }
    }

    var tint: Color {
        switch self {
        case .counting: return Color(red: 0.96, green: 0.36, blue: 0.36)
        case .colors: return Color(red: 0.98, green: 0.62, blue: 0.20)
        case .shapes: return Color(red: 0.30, green: 0.69, blue: 0.40)
        case .letters: return Color(red: 0.25, green: 0.53, blue: 0.93)
        case .patterns: return Color(red: 0.58, green: 0.40, blue: 0.86)
        case .memory: return Color(red: 0.12, green: 0.70, blue: 0.75)
        case .blocks: return Color(red: 0.95, green: 0.45, blue: 0.55)
        case .moreLess: return Color(red: 0.90, green: 0.45, blue: 0.65)
        case .syllables: return Color(red: 0.95, green: 0.55, blue: 0.30)
        case .rhymes: return Color(red: 0.20, green: 0.65, blue: 0.55)
        case .clock: return Color(red: 0.35, green: 0.45, blue: 0.80)
        case .buildNumbers: return Color(red: 0.10, green: 0.50, blue: 0.65)
        case .missingNumber: return Color(red: 0.85, green: 0.35, blue: 0.30)
        case .positions: return Color(red: 0.55, green: 0.42, blue: 0.30)
        case .story: return Color(red: 0.45, green: 0.35, blue: 0.75)
        case .english: return Color(red: 0.20, green: 0.40, blue: 0.75)
        }
    }

    /// Wird bei der ersten Aufgabe einer Runde an die Anweisung angehängt, damit das Kind weiß, wo es tippen soll.
    var tapHint: String? {
        switch self {
        case .counting: return "Tippe unten auf die richtige Zahl!"
        case .colors, .memory: return nil
        case .blocks: return "Zieh die Bausteine in die Lücken. Tipp drauf, dann drehen sie sich!"
        case .shapes: return "Tippe auf die richtige Form!"
        case .letters, .patterns: return "Tippe unten auf das richtige Bild!"
        case .moreLess: return "Tippe auf das richtige Bild!"
        case .syllables: return "Tippe unten, wie oft du klatschst!"
        case .rhymes: return "Tippe auf das Bild, das sich reimt!"
        case .clock: return "Tippe auf die richtige Uhr!"
        case .buildNumbers: return "Tippe unten auf die richtigen Ziffern!"
        case .missingNumber: return "Tippe unten auf die fehlende Zahl!"
        case .positions: return "Tippe auf das richtige Bild!"
        case .story, .english: return nil
        }
    }

    /// Erklärung für Eltern, was das Spiel fördert.
    var parentInfo: String {
        switch self {
        case .counting:
            return "Mengen erfassen und Zahlen zuordnen – je nach Können bis 5, 10 oder 20. Durch Antippen der Bilder zählt Ihr Kind laut mit; das übt die Eins-zu-eins-Zuordnung."
        case .colors:
            return "Grund- und Mischfarben benennen und wiedererkennen."
        case .shapes:
            return "Geometrische Grundformen unterscheiden – unabhängig von ihrer Farbe."
        case .letters:
            return "Anlaute hören und erste Buchstaben kennenlernen. Die Buchstaben werden – wie in Kita und Schule – als Laut mit einem Ankerwort gesprochen: „M, M, Mama“ statt „Em“."
        case .patterns:
            return "Regelmäßigkeiten erkennen und fortsetzen – eine Grundlage für mathematisches und logisches Denken. In fünf Stufen von einfachen Wechseln (rot, blau, rot, blau) bis zu Mustern aus vier Teilen."
        case .blocks:
            return "Formen drehen und einpassen – wie Tetris, aber ohne Zeitdruck und ohne „Game over“. Ihr Kind trainiert räumliches Vorstellungsvermögen (mentale Rotation) und das Zusammenspiel von Teil und Ganzem. In sechs Stufen: von zwei Steinen in passender Lage über Drehen und einen Stein, der nirgends passt, bis zu sechs Steinen, deren Lücken sich berühren."
        case .memory:
            return "Konzentration und visuelles Gedächtnis trainieren, Tiernamen festigen."
        case .moreLess:
            return "Mengen vergleichen – zuerst mit knappem Unterschied, sodass Ihr Kind zählen statt schätzen muss. Danach kommen „Täuschbilder“, bei denen die kleinere Menge breiter verteilt ist, und die Antwort „gleich viele“. Auf der höchsten Stufe werden Zahlen bis 20 ohne Bilder verglichen – eine wichtige Grundlage für Mathe in der Schule."
        case .syllables:
            return "Wörter in Silben zerlegen. Silbenklatschen ist eine bewährte Vorübung für das Lesen- und Schreibenlernen."
        case .rhymes:
            return "Reime erkennen. Zusammen mit Silben und Anlauten bildet das die phonologische Bewusstheit – die wichtigste Vorläuferfähigkeit für das Lesen- und Schreibenlernen."
        case .clock:
            return "Die analoge Uhr kennenlernen: erst volle, dann halbe Stunden."
        case .missingNumber:
            return "Zahlen in ihrer Reihenfolge kennen: Welche Zahl kommt vor, welche nach einer anderen? Das Verständnis der Zahlenreihe gilt als einer der wichtigsten Grundsteine für Mathe in der Schule. Erst bis 10, dann bis 20, zuletzt auch rückwärts."
        case .positions:
            return "Raum-Lage-Begriffe verstehen: zuerst auf, unter und neben, dann vor und hinter, zuletzt links und rechts. Räumliches Denken und die passenden Wörter dazu helfen später in Mathe – und gerade links und rechts sind oft Thema bei der Einschulungsuntersuchung."
        case .story:
            return "Bildergeschichten in die richtige Reihenfolge bringen: Was passiert zuerst, was danach? Das übt zeitliche Abfolgen, Ursache und Wirkung – und das Erzählen."
        case .english:
            return "Erste englische Wörter: Farben, Zahlen, Tiere, Essen und Körperteile, gesprochen von einer amerikanischen Stimme. Ihr Kind hört ein Wort und zeigt das passende Bild – es lernt durch Hören und Verstehen, ganz ohne Lesen, so wie Kinder auch ihre Muttersprache lernen. Huhu sagt danach auf Deutsch, was das Wort bedeutet. Wörter, die noch nicht sitzen, kommen öfter dran."
        case .buildNumbers:
            return "Zahlen lesen und aus Ziffern zusammensetzen. Zehnerstangen zeigen, was die Ziffern bedeuten: Die 8 in der 80 steht für acht Zehner. Erst 10 bis 20, dann volle Zehner, zuletzt alle Zahlen bis 99 – dort übt Ihr Kind die „verdrehte“ deutsche Sprechweise: Bei „vierundzwanzig“ hört man die 4 zuerst, geschrieben wird aber zuerst die 2."
        }
    }

    /// Fördertipps: Ideen zum gemeinsamen Üben im Alltag – ganz ohne Bildschirm.
    var tips: [String] {
        switch self {
        case .counting:
            return [
                "Zählen Sie gemeinsam Treppenstufen, Knöpfe oder Löffel beim Tischdecken.",
                "Beim Zählen auf jeden Gegenstand zeigen oder ihn antippen – ein Gegenstand, eine Zahl.",
                "Würfelspiele wie „Mensch ärgere dich nicht“ üben Mengen ganz nebenbei.",
            ]
        case .colors:
            return [
                "Spielen Sie „Ich sehe was, was du nicht siehst, und das ist rot“.",
                "Sortieren Sie gemeinsam Wäsche, Bausteine oder Gummibärchen nach Farben.",
                "Hinweis: Etwa jeder zwölfte Junge hat eine Rot-Grün-Schwäche. Verwechselt Ihr Kind diese Farben dauerhaft, sprechen Sie das bei der nächsten Vorsorgeuntersuchung an.",
            ]
        case .shapes:
            return [
                "Formen im Alltag suchen: Das Fenster ist ein Rechteck, der Teller ein Kreis.",
                "Mit Knete oder Bauklötzen Formen nachbauen.",
                "Formen mit dem Finger in die Luft oder in den Sand malen.",
            ]
        case .letters:
            return [
                "Anlaut-Spiel beim Einkaufen: „Was fängt mit mmm an?“ – Milch, Möhre, Marmelade!",
                "Sprechen Sie Laute, nicht Buchstabennamen: „mmm“ statt „Em“.",
                "Den Anfangsbuchstaben des eigenen Namens suchen – auf Schildern, Packungen, Büchern.",
            ]
        case .patterns:
            return [
                "Perlen in einem Muster auffädeln: rot, blau, rot, blau …",
                "Klatsch-Muster: klatschen, stampfen, klatschen, stampfen – wer macht weiter?",
                "Beim Tischdecken abwechseln: Teller, Becher, Teller, Becher.",
            ]
        case .blocks:
            return [
                "Mit Bauklötzen oder Duplo nach Vorlage bauen: „Kannst du meinen Turm nachbauen?“",
                "Tangram oder Puzzle gemeinsam legen – und laut überlegen, wie man ein Teil drehen muss.",
                "Beim Einräumen helfen lassen: Wie passen die Dosen in den Schrank oder die Teller in die Spülmaschine?",
            ]
        case .memory:
            return [
                "Tisch-Memory mit Alltagsgegenständen: Fünf Dinge zeigen, abdecken – was fehlt?",
                "Klassisches Karten-Memory mit wenigen Paaren beginnen.",
                "Beim Einkaufen: „Kannst du dir drei Sachen merken, die wir brauchen?“",
            ]
        case .moreLess:
            return [
                "Beim Teilen: Wer hat mehr Weintrauben? Erst schätzen, dann nachzählen.",
                "Zwei Häufchen Bausteine bauen und vergleichen: Wo sind weniger?",
                "Ins Wasserglas schauen: Wo ist mehr drin?",
            ]
        case .syllables:
            return [
                "Namen klatschen: Ma-ma, Pa-pa und der eigene Name.",
                "Beim Spazierengehen zu jeder Silbe einen Schritt machen: Ba-na-ne = drei Schritte.",
                "Silben-Roboter spielen: Wörter wie ein Roboter abgehackt sprechen.",
            ]
        case .rhymes:
            return [
                "Reime-Ping-Pong: Sie sagen ein Wort, Ihr Kind findet einen Reim – auch Quatschwörter zählen!",
                "Kinderreime und Abzählverse gemeinsam sprechen und das letzte Wort weglassen.",
                "Beim Vorlesen innehalten: „Die Maus wohnt in einem …?“",
            ]
        case .clock:
            return [
                "Eine Spielzeuguhr oder eine echte Wanduhr gemeinsam anschauen und stellen.",
                "Feste Zeiten benennen: „Um sechs Uhr gibt es Abendessen.“",
                "Erst nur volle Stunden üben – halbe Stunden kommen später ganz von allein.",
            ]
        case .missingNumber:
            return [
                "Treppenstufen zählen – vorwärts beim Hochgehen, rückwärts beim Runtergehen.",
                "Zahlen-Raten: „Ich denke an die Zahl nach der Vier. Welche ist es?“",
                "Einen Countdown spielen: „Zehn, neun, acht … Start!“",
            ]
        case .positions:
            return [
                "Teddy verstecken: „Ich habe ihn unter das Kissen gelegt!“ – dann tauschen.",
                "Beim Aufräumen Wege beschreiben: „Leg das Buch neben die Lampe.“",
                "Bilderbücher anschauen und fragen: „Wer sitzt hinter dem Baum?“",
            ]
        case .story:
            return [
                "Den Tag gemeinsam nacherzählen: Was haben wir zuerst gemacht, was danach?",
                "Beim Backen oder Zähneputzen die Schritte der Reihe nach benennen.",
                "Beim Vorlesen innehalten: „Was glaubst du, passiert als Nächstes?“",
            ]
        case .english:
            return [
                "Englische Wörter in den Alltag einstreuen: „Can you find something red?“ beim Spaziergang.",
                "Gemeinsam zählen – mal auf Deutsch, mal auf Englisch: one, two, three …",
                "Englische Kinderlieder wie „Head, Shoulders, Knees and Toes“ singen und dazu zeigen.",
            ]
        case .buildNumbers:
            return [
                "Zehnerbündel basteln: je zehn Strohhalme oder Eisstiele mit einem Gummi bündeln – wie viele Bündel sind dreißig?",
                "Hausnummern, Busnummern und Preisschilder gemeinsam lesen: Welche Ziffer steht vorne, welche hinten?",
                "Mit Münzen legen: 23 Cent sind zwei Zehn-Cent-Stücke und drei Ein-Cent-Stücke.",
            ]
        }
    }
}
