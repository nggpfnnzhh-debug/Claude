import SwiftUI

/// Gemeinsamer Ablauf für alle Auswahl-Spiele: Anweisung hören, Antwort antippen, Lob, nächste Aufgabe.
///
/// Pädagogische Leitlinien:
/// - Falsche Antworten werden ausgegraut und freundlich erklärt – keine Strafen.
/// - Nach zwei Fehlversuchen hilft Huhu (zeigt die Lösung bzw. zählt mit), statt das Kind raten zu lassen.
/// - Gelobt wird auch der Weg: genaues Hinschauen, Nicht-Aufgeben.
/// - Wie oft beim ersten Versuch richtig geantwortet wird, steuert die Schwierigkeit und die Fördertipps.
struct QuizView: View {
    let game: Game
    let onExit: () -> Void

    @EnvironmentObject private var progress: ProgressStore

    @State private var tasks: [QuizTask] = []
    @State private var index = 0
    @State private var wrongIDs: Set<UUID> = []
    @State private var solvedID: UUID?
    @State private var mistakesInTask = 0
    @State private var firstTryCount = 0
    @State private var hintActive = false
    @State private var finished = false
    /// Zeigt in der ersten Aufgabe einer Runde mit einem pulsierenden Rahmen, wo getippt wird.
    @State private var showTapArea = true

    private var currentTask: QuizTask? {
        tasks.indices.contains(index) ? tasks[index] : nil
    }

    var body: some View {
        ZStack {
            game.tint.opacity(0.15).ignoresSafeArea()

            VStack(spacing: 16) {
                GameTopBar(
                    tint: game.tint,
                    completed: index + (solvedID == nil ? 0 : 1),
                    total: tasks.count,
                    onExit: onExit,
                    onRepeat: repeatInstruction
                )

                if let task = currentTask {
                    Spacer(minLength: 0)
                    PromptView(prompt: task.prompt, tint: game.tint, countAlong: hintActive)
                        .id(task.id)
                    Spacer(minLength: 0)
                    ChoiceRow(
                        choices: task.choices,
                        wrongIDs: wrongIDs,
                        solvedID: solvedID,
                        hintedID: hintActive ? task.choices.first(where: \.isCorrect)?.id : nil
                    ) { choice in
                        select(choice, in: task)
                    }
                    .tapArea(active: index == 0 && showTapArea, tint: game.tint)
                    .id("choices-\(task.id)")
                    Spacer(minLength: 0)
                }
            }
            .padding()

            if finished {
                CelebrationView(tint: game.tint, onAgain: start, onHome: onExit)
                    .transition(.opacity)
            }
        }
        .onAppear {
            if tasks.isEmpty { start() }
        }
        // Nach richtiger Antwort erst weiter, wenn Huhu fertig gelobt hat – sonst spricht sie
        // noch über die alte Aufgabe, während schon die neue zu sehen ist.
        // Wird beim Verlassen automatisch abgebrochen.
        .task(id: solvedID) {
            guard solvedID != nil else { return }
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await Speaker.shared.waitUntilQuiet()
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            advance()
        }
    }

    private func start() {
        tasks = TaskFactory.tasks(for: game, level: progress.level(for: game))
        index = 0
        firstTryCount = 0
        resetTaskState()
        withAnimation { finished = false }
        showTapArea = true
        Speaker.shared.say(instruction(for: 0))
    }

    private func resetTaskState() {
        wrongIDs = []
        solvedID = nil
        mistakesInTask = 0
        hintActive = false
    }

    private func repeatInstruction() {
        guard currentTask != nil else { return }
        Speaker.shared.say(instruction(for: index))
    }

    /// Bei der ersten Aufgabe einer Runde mit Hinweis, wo getippt wird; danach nur die kurze Frage.
    private func instruction(for taskIndex: Int) -> String {
        guard tasks.indices.contains(taskIndex) else { return "" }
        let base = tasks[taskIndex].instruction
        if taskIndex == 0, let hint = game.tapHint {
            return "\(base) \(hint)"
        }
        return base
    }

    private func select(_ choice: Choice, in task: QuizTask) {
        guard solvedID == nil, !wrongIDs.contains(choice.id) else { return }
        withAnimation { showTapArea = false }
        if choice.isCorrect {
            if mistakesInTask == 0 { firstTryCount += 1 }
            if game == .english { EnglishWords.noteResult(of: task, firstTry: mistakesInTask == 0) }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
                solvedID = choice.id
                hintActive = false
            }
            Haptics.success()
            Speaker.shared.say("\(Phrases.praise(afterMistakes: mistakesInTask > 0)) \(task.correctFeedback)")
        } else {
            mistakesInTask += 1
            withAnimation(.easeOut(duration: 0.25)) {
                _ = wrongIDs.insert(choice.id)
            }
            Haptics.soft()
            let remaining = task.choices.filter { !$0.isCorrect && !wrongIDs.contains($0.id) }
            if mistakesInTask >= 2, !remaining.isEmpty {
                // Huhu hilft: nicht weiter raten lassen, sondern zeigen bzw. gemeinsam zählen.
                withAnimation(.easeInOut) { hintActive = true }
                if case .objects = task.prompt {
                    Speaker.shared.say(Lines.countingHint)
                } else {
                    Speaker.shared.say("\(choice.wrongFeedback) \(Lines.hint)")
                }
            } else {
                Speaker.shared.say(choice.wrongFeedback)
            }
        }
    }

    private func advance() {
        if index + 1 < tasks.count {
            withAnimation(.easeInOut) {
                index += 1
                resetTaskState()
            }
            Speaker.shared.say(tasks[index].instruction)
        } else {
            progress.completeRound(for: game, result: RoundResult(firstTry: firstTryCount, total: tasks.count))
            withAnimation(.spring()) { finished = true }
        }
    }
}

// MARK: - Aufgabenbereich

struct PromptView: View {
    let prompt: Prompt
    let tint: Color
    /// Huhus Hilfe beim Zählen: alle Bilder werden nacheinander laut gezählt.
    var countAlong = false

    @Environment(\.layoutScale) private var scale

    var body: some View {
        switch prompt {
        case let .objects(emoji, count):
            CountingObjectsView(emoji: emoji, count: count, countAlong: countAlong)
        case let .letter(letter, sound):
            Button {
                Speaker.shared.say(sound)
            } label: {
                Text("\(letter) \(letter.lowercased())")
                    .font(.system(size: 120 * scale, weight: .heavy, design: .rounded))
                    .foregroundColor(tint)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 8)
                    .cardBackground()
            }
            .buttonStyle(BouncyButtonStyle())
            .accessibilityLabel("Buchstabe \(letter)")
        case let .sequence(items):
            SequenceView(items: items, tint: tint)
        case let .word(emoji, syllables):
            Button {
                Speaker.shared.say(syllables)
            } label: {
                VStack(spacing: 4) {
                    Text(emoji)
                        .font(.system(size: 110 * scale))
                    Image(systemName: "ear.fill")
                        .font(.system(size: 22 * scale))
                        .foregroundColor(tint)
                }
                .padding(.horizontal, 36)
                .padding(.vertical, 16)
                .cardBackground()
            }
            .buttonStyle(BouncyButtonStyle())
            .accessibilityLabel("Wort anhören")
        case let .numberLine(numbers):
            NumberLineView(numbers: numbers, tint: tint)
        case let .listen(word):
            Button {
                Speaker.shared.say(word)
            } label: {
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 80 * scale, weight: .bold))
                    .foregroundColor(tint)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 28)
                    .cardBackground()
            }
            .buttonStyle(BouncyButtonStyle())
            .accessibilityLabel("Wort nochmal anhören")
        case .empty:
            EmptyView()
        }
    }
}

/// Zeigt die zu zählenden Bilder. Jedes Antippen zählt laut weiter.
struct CountingObjectsView: View {
    let emoji: String
    let count: Int
    var countAlong = false

    @State private var tapOrder: [Int: Int] = [:]
    @Environment(\.layoutScale) private var scale

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: min(count, 5))
    }

    /// Bei bis zu 20 Bildern etwas kleiner, damit alles auf den Bildschirm passt.
    private var emojiSize: CGFloat { (count > 10 ? 40 : 54) * scale }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(0..<count, id: \.self) { index in
                Button {
                    tap(index)
                } label: {
                    Text(emoji)
                        .font(.system(size: emojiSize))
                        .frame(minWidth: emojiSize * 1.1, minHeight: emojiSize * 1.15)
                        .scaleEffect(tapOrder[index] == nil ? 1 : 1.12)
                        .overlay(alignment: .topTrailing) {
                            if let number = tapOrder[index] {
                                Text("\(number)")
                                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(width: 28, height: 28)
                                    .background(Circle().fill(Color.accentColor))
                                    .offset(x: 4, y: -4)
                                    .transition(.scale)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .frame(maxWidth: CGFloat(min(count, 5)) * (emojiSize + 36) + 40)
        .cardBackground()
        .task(id: countAlong) {
            guard countAlong else { return }
            await countAllTogether()
        }
    }

    private func tap(_ index: Int) {
        guard tapOrder[index] == nil else { return }
        let number = tapOrder.count + 1
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            tapOrder[index] = number
        }
        if Phrases.numberWords.indices.contains(number) {
            Speaker.shared.say(Phrases.numberWords[number])
        }
    }

    /// Huhu zählt mit: von vorn, Bild für Bild, mit hörbarer Zahl.
    private func countAllTogether() async {
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        withAnimation { tapOrder = [:] }
        for index in 0..<count {
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                tapOrder[index] = index + 1
            }
            if Phrases.numberWords.indices.contains(index + 1) {
                Speaker.shared.say(Phrases.numberWords[index + 1], interrupt: false)
            }
            try? await Task.sleep(nanoseconds: 750_000_000)
        }
    }
}

struct SequenceView: View {
    let items: [String]
    let tint: Color

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(size: 84)
            row(size: 70)
            row(size: 56)
            row(size: 44)
            row(size: 34)
            row(size: 26)
        }
        .accessibilityLabel("Muster")
    }

    private func row(size: CGFloat) -> some View {
        HStack(spacing: size * 0.15) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Text(item).font(.system(size: size))
            }
            Text("?")
                .font(.system(size: size * 0.8, weight: .heavy, design: .rounded))
                .foregroundColor(tint)
                .frame(width: size * 1.25, height: size * 1.25)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(tint, style: StrokeStyle(lineWidth: 3, dash: [6]))
                )
        }
        .padding(size * 0.35)
        .cardBackground()
        .fixedSize()
    }
}

// MARK: - Antwortkarten

struct ChoiceRow: View {
    let choices: [Choice]
    let wrongIDs: Set<UUID>
    let solvedID: UUID?
    var hintedID: UUID?
    let onSelect: (Choice) -> Void

    @Environment(\.layoutScale) private var scale

    /// Vier Karten passen auf dem iPhone nur sehr klein nebeneinander (z. B. Uhren) – dann 2 × 2.
    private var usesTwoRows: Bool { choices.count == 4 && scale <= 1 }

    /// Bilder mit Tisch brauchen Breite – auf dem iPhone untereinander.
    private var usesColumn: Bool {
        guard scale <= 1, let first = choices.first, case .scene = first.content else { return false }
        return true
    }

    /// „Gleich viele“-Karte, falls vorhanden – sie kommt auf dem iPhone unter die beiden Mengen.
    private var sameChoice: Choice? {
        guard scale <= 1 else { return nil }
        return choices.first { $0.content == .same }
    }

    var body: some View {
        Group {
            if let same = sameChoice {
                VStack(spacing: 14) {
                    HStack(spacing: 16) {
                        cards(choices.filter { $0.id != same.id })
                    }
                    cards([same])
                        .frame(maxWidth: 120)
                }
            } else if usesColumn {
                VStack(spacing: 12) {
                    cards
                }
                .frame(maxWidth: 300)
            } else if usesTwoRows {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                    cards
                }
                .frame(maxWidth: 340)
            } else {
                HStack(spacing: 16 * scale) {
                    cards
                }
            }
        }
        .frame(maxWidth: 720 * scale)
    }

    private var cards: some View {
        cards(choices)
    }

    private func cards(_ list: [Choice]) -> some View {
        ForEach(list) { choice in
            Button {
                onSelect(choice)
            } label: {
                ChoiceCard(
                    content: choice.content,
                    isWrong: wrongIDs.contains(choice.id),
                    isSolved: solvedID == choice.id,
                    isHinted: hintedID == choice.id
                )
            }
            .buttonStyle(BouncyButtonStyle())
            .accessibilityLabel(choice.spokenName)
        }
    }
}

struct ChoiceCard: View {
    let content: ChoiceContent
    let isWrong: Bool
    let isSolved: Bool
    var isHinted = false

    @Environment(\.layoutScale) private var scale
    @State private var pulse = false

    /// Mengen-Karten (Mehr oder weniger?) brauchen mehr Platz.
    private var maxWidth: CGFloat {
        switch content {
        case .group: return 260 * scale
        case .scene: return 300 * scale
        default: return 160 * scale
        }
    }

    private var aspectRatio: CGFloat {
        if case .scene = content { return 1.5 }
        return 1
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 6, y: 4)
            ChoiceContentView(content: content)
                .padding(16)
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .frame(maxWidth: maxWidth)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(borderColor, lineWidth: 6)
        )
        .overlay(alignment: .topTrailing) {
            if isSolved {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(.green)
                    .background(Circle().fill(Color.white))
                    .offset(x: 8, y: -8)
                    .transition(.scale)
            }
        }
        .scaleEffect(isSolved ? 1.08 : (isHinted && pulse ? 1.07 : 1))
        .opacity(isWrong ? 0.3 : 1)
        .onChange(of: isHinted) { hinted in
            if hinted {
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { pulse = true }
            } else {
                pulse = false
            }
        }
    }

    private var borderColor: Color {
        if isSolved { return .green }
        if isHinted { return Color(red: 1.0, green: 0.78, blue: 0.1) }
        return .clear
    }
}

struct ChoiceContentView: View {
    let content: ChoiceContent

    @Environment(\.layoutScale) private var scale

    var body: some View {
        switch content {
        case let .number(value):
            Text("\(value)")
                .font(.system(size: 72 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.3))
                .minimumScaleFactor(0.4)
        case let .color(color, symbol):
            Image(systemName: symbol)
                .resizable()
                .scaledToFit()
                .foregroundColor(color)
        case let .shape(kind, color, rotation):
            ShapeView(kind: kind, color: color)
                .rotationEffect(.degrees(rotation))
        case let .emoji(emoji):
            Text(emoji)
                .font(.system(size: 80 * scale))
                .minimumScaleFactor(0.3)
        case let .group(emoji, count, spread, _):
            GroupView(emoji: emoji, count: count, spread: spread)
        case .same:
            VStack(spacing: 4 * scale) {
                Text("=")
                    .font(.system(size: 64 * scale, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.3))
                Text("gleich viele")
                    .font(.system(size: 16 * scale, weight: .bold, design: .rounded))
                    .foregroundColor(.secondary)
                    .minimumScaleFactor(0.5)
            }
        case let .claps(count):
            let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: count == 1 ? 1 : 2)
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(0..<count, id: \.self) { _ in
                    Text("👏")
                        .font(.system(size: (count == 1 ? 64 : 38) * scale))
                        .minimumScaleFactor(0.5)
                }
            }
        case let .clock(hour, minute):
            ClockFace(hour: hour, minute: minute)
        case let .scene(animal, position, tablecloth):
            SceneView(animal: animal, position: position, tablecloth: tablecloth)
        case let .numberDots(value):
            NumberDotsView(value: value)
        }
    }
}

/// Ziffer mit Punkten darunter (je Reihe höchstens fünf, wie auf dem Rechenschieber).
struct NumberDotsView: View {
    let value: Int

    @Environment(\.layoutScale) private var scale

    var body: some View {
        VStack(spacing: 6 * scale) {
            Text("\(value)")
                .font(.system(size: 54 * scale, weight: .heavy, design: .rounded))
                .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.3))
                .minimumScaleFactor(0.4)
            VStack(spacing: 4 * scale) {
                ForEach(0..<((value + 4) / 5), id: \.self) { row in
                    HStack(spacing: 4 * scale) {
                        ForEach(0..<min(5, value - row * 5), id: \.self) { _ in
                            Circle()
                                .fill(Color(red: 0.96, green: 0.36, blue: 0.36))
                                .frame(width: 12 * scale, height: 12 * scale)
                        }
                    }
                }
            }
        }
    }
}

/// Analoge Kinderuhr: kurzer, dicker roter Stundenzeiger, langer blauer Minutenzeiger.
struct ClockFace: View {
    let hour: Int
    let minute: Int

    private let ink = Color(red: 0.25, green: 0.2, blue: 0.4)

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let radius = size / 2
            ZStack {
                Circle().fill(Color.white)
                Circle().stroke(ink, lineWidth: size * 0.05)
                ForEach(1...12, id: \.self) { number in
                    let angle = Double(number) / 12 * 2 * .pi - .pi / 2
                    Text("\(number)")
                        .font(.system(size: size * 0.12, weight: .bold, design: .rounded))
                        .foregroundColor(ink)
                        .position(
                            x: radius + cos(angle) * radius * 0.74,
                            y: radius + sin(angle) * radius * 0.74
                        )
                }
                hand(length: radius * 0.48, width: size * 0.07, degrees: (Double(hour % 12) + Double(minute) / 60) * 30,
                     color: Color(red: 0.9, green: 0.25, blue: 0.25))
                hand(length: radius * 0.75, width: size * 0.04, degrees: Double(minute) * 6,
                     color: Color(red: 0.2, green: 0.45, blue: 0.95))
                Circle().fill(ink).frame(width: size * 0.09, height: size * 0.09)
            }
            .frame(width: size, height: size)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func hand(length: CGFloat, width: CGFloat, degrees: Double, color: Color) -> some View {
        Capsule()
            .fill(color)
            .frame(width: width, height: length)
            .offset(y: -length / 2)
            .rotationEffect(.degrees(degrees))
    }
}

/// Zahlenreihe mit einer Lücke: 1 2 ? 4
struct NumberLineView: View {
    let numbers: [Int?]
    let tint: Color

    @Environment(\.layoutScale) private var scale

    var body: some View {
        HStack(spacing: 8 * scale) {
            ForEach(Array(numbers.enumerated()), id: \.offset) { _, number in
                Group {
                    if let number {
                        Text("\(number)")
                            .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.3))
                            .background(
                                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                                    .fill(Color.white)
                                    .frame(width: 58 * scale, height: 70 * scale)
                                    .shadow(color: .black.opacity(0.1), radius: 3, y: 2)
                            )
                    } else {
                        Text("?")
                            .foregroundColor(tint)
                            .background(
                                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                                    .strokeBorder(tint, style: StrokeStyle(lineWidth: 3, dash: [6]))
                                    .frame(width: 58 * scale, height: 70 * scale)
                            )
                    }
                }
                .font(.system(size: 40 * scale, weight: .heavy, design: .rounded))
                .frame(width: 58 * scale, height: 70 * scale)
            }
        }
        .padding(14 * scale)
        .cardBackground()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(numbers.map { $0.map(String.init) ?? "Lücke" }.joined(separator: ", "))
    }
}

/// Ein Tisch und ein Tier – auf, unter, neben, vor, hinter oder links/rechts neben dem Tisch.
/// Für vor/hinter hängt eine Tischdecke bis zum Boden: Dahinter schaut nur der Kopf hervor,
/// davor sieht man das ganze Tier vor der Decke.
struct SceneView: View {
    let animal: String
    let position: SpatialPosition
    var tablecloth = false

    private let wood = Color(red: 0.62, green: 0.40, blue: 0.22)
    private let cloth = Color(red: 0.85, green: 0.30, blue: 0.30)

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            let size = h * 0.24
            let topY = h * 0.42
            let floorY = h * 0.88

            ZStack {
                // Boden
                Rectangle()
                    .fill(Color.gray.opacity(0.25))
                    .frame(width: w * 0.92, height: 3)
                    .position(x: w / 2, y: floorY)

                // Hinter und unter dem Tisch: zuerst zeichnen, damit der Tisch davor liegt.
                if position == .behind {
                    animalText(size * 0.85).position(x: w / 2, y: topY - size * 0.3)
                }
                if position == .under {
                    animalText(size * 0.85).position(x: w / 2, y: floorY - size * 0.42)
                }

                // Tisch: zwei Beine und Platte
                ForEach([0.31, 0.69], id: \.self) { x in
                    Rectangle()
                        .fill(wood)
                        .frame(width: w * 0.04, height: floorY - topY)
                        .position(x: w * x, y: (topY + floorY) / 2)
                }
                if tablecloth {
                    // Tischdecke hängt fast bis zum Boden – die Tischbeine schauen unten noch heraus.
                    let clothBottom = floorY - h * 0.08
                    RoundedRectangle(cornerRadius: 6)
                        .fill(cloth)
                        .overlay(
                            Rectangle()
                                .fill(Color.white.opacity(0.35))
                                .frame(height: h * 0.025)
                                .offset(y: -h * 0.04),
                            alignment: .bottom
                        )
                        .frame(width: w * 0.62, height: clothBottom - topY + h * 0.04)
                        .position(x: w / 2, y: (topY - h * 0.04 + clothBottom) / 2)
                }
                RoundedRectangle(cornerRadius: 3)
                    .fill(wood)
                    .frame(width: w * (tablecloth ? 0.64 : 0.56), height: h * 0.08)
                    .position(x: w / 2, y: topY)

                switch position {
                case .on:
                    animalText(size).position(x: w / 2, y: topY - h * 0.04 - size * 0.5)
                case .beside, .right:
                    animalText(size).position(x: w * 0.87, y: floorY - size * 0.5)
                case .left:
                    animalText(size).position(x: w * 0.13, y: floorY - size * 0.5)
                case .inFront:
                    // Ganz zu sehen, vor der Decke und etwas größer: näher beim Betrachter.
                    animalText(size * 1.2).position(x: w / 2, y: floorY - size * 0.5)
                case .under, .behind:
                    EmptyView()
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func animalText(_ size: CGFloat) -> some View {
        Text(animal).font(.system(size: size))
    }
}

/// Eine Menge gleicher Bilder. `spread` zeigt wenige Bilder groß und weit verteilt (Täuschbild),
/// sonst liegen sie eng beieinander. Die Größe richtet sich nach dem Platz auf der Karte.
struct GroupView: View {
    let emoji: String
    let count: Int
    var spread = false

    var body: some View {
        GeometryReader { proxy in
            let columns = spread ? (count <= 4 ? 2 : 3) : (count <= 4 ? 2 : (count <= 9 ? 3 : 4))
            let rows = Int((Double(count) / Double(columns)).rounded(.up))
            let gap: CGFloat = spread ? proxy.size.width * 0.08 : 1
            let cell = min(
                (proxy.size.width - gap * CGFloat(columns - 1)) / CGFloat(columns),
                (proxy.size.height - gap * CGFloat(rows - 1)) / CGFloat(rows)
            )
            // Eng: kleinere Bilder. Weit: größere Bilder mit viel Abstand.
            let size = cell * (spread ? 0.82 : 0.62)
            VStack(spacing: gap) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: gap) {
                        ForEach(0..<min(columns, count - row * columns), id: \.self) { _ in
                            Text(emoji)
                                .font(.system(size: size))
                                .frame(width: cell, height: cell)
                        }
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}
