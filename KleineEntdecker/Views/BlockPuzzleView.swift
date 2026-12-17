import SwiftUI

/// „Huhus Bausteine“: Steine in die Lücken der Figur ziehen, antippen zum Drehen. Kein Zeitdruck, kein „Game over“.
struct BlockPuzzleView: View {
    let game: Game
    let onExit: () -> Void

    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.layoutScale) private var scale
    @State private var level = 0
    @State private var puzzles: [BlockPuzzle] = []
    @State private var index = 0
    /// Lücke → Stein, der darin liegt.
    @State private var placed: [UUID: UUID] = [:]
    @State private var rotations: [UUID: Int] = [:]
    @State private var dragging: UUID?
    @State private var dragOffset: CGSize = .zero
    @State private var boardFrame: CGRect = .zero
    @State private var mistakesInPuzzle = 0
    @State private var firstTryCount = 0
    @State private var hint: (hole: UUID, piece: UUID)?
    @State private var showTapArea = true
    @State private var solved = false
    @State private var finished = false

    private let space = "blocks"
    /// Steine liegen unten etwas kleiner als in der Figur.
    private let trayFactor: CGFloat = 0.6

    private var puzzle: BlockPuzzle? {
        puzzles.indices.contains(index) ? puzzles[index] : nil
    }

    var body: some View {
        ZStack {
            game.tint.opacity(0.15).ignoresSafeArea()

            GeometryReader { proxy in
                let cell = cellSize(for: proxy.size)
                VStack(spacing: 14 * scale) {
                    GameTopBar(
                        tint: game.tint,
                        completed: index + (solved ? 1 : 0),
                        total: puzzles.count,
                        onExit: onExit,
                        onRepeat: repeatInstruction
                    )
                    if let puzzle {
                        Spacer(minLength: 0)
                        board(puzzle, cell: cell)
                            .id(puzzle.id)
                        Spacer(minLength: 0)
                        tray(puzzle, boardCell: cell, width: proxy.size.width)
                            .tapArea(active: index == 0 && showTapArea, tint: game.tint)
                        Spacer(minLength: 0)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .padding()
            .coordinateSpace(name: space)

            if finished {
                CelebrationView(tint: game.tint, onAgain: start, onHome: onExit)
                    .transition(.opacity)
            }
        }
        .onAppear {
            if puzzles.isEmpty { start() }
        }
        .task(id: solved) {
            guard solved else { return }
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            await Speaker.shared.waitUntilQuiet()
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            advance()
        }
    }

    private func cellSize(for size: CGSize) -> CGFloat {
        let columns = CGFloat(puzzle?.figure.columns ?? 7)
        let rows = CGFloat(puzzle?.figure.rows.count ?? 7)
        // Etwa die Hälfte der Höhe für die Figur, der Rest für die Steine.
        return min((size.width - 24) / columns, size.height * 0.48 / rows, 52 * scale)
    }

    // MARK: - Figur

    private func board(_ puzzle: BlockPuzzle, cell: CGFloat) -> some View {
        let figure = puzzle.figure
        return ZStack(alignment: .topLeading) {
            ForEach(Array(puzzle.fixed), id: \.self) { position in
                cellView(color: figure.color.opacity(solved ? 1 : 0.45), cell: cell)
                    .offset(x: CGFloat(position.x) * cell, y: CGFloat(position.y) * cell)
            }
            ForEach(puzzle.holes) { hole in
                let piece = placed[hole.id].flatMap { id in puzzle.pieces.first { $0.id == id } }
                ForEach(Array(hole.cells), id: \.self) { position in
                    Group {
                        if let piece {
                            cellView(color: solved ? figure.color : piece.color, cell: cell)
                        } else {
                            RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                                .fill(Color.white.opacity(0.85))
                                .overlay(
                                    RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                                        .strokeBorder(hint?.hole == hole.id ? Color.yellow : game.tint.opacity(0.6),
                                                      style: StrokeStyle(lineWidth: hint?.hole == hole.id ? 4 : 2, dash: [5]))
                                )
                                .frame(width: cell, height: cell)
                        }
                    }
                    .offset(x: CGFloat(position.x) * cell, y: CGFloat(position.y) * cell)
                }
            }
        }
        .frame(width: CGFloat(figure.columns) * cell, height: CGFloat(figure.rows.count) * cell, alignment: .topLeading)
        .overlay {
            if solved {
                Text(figure.emoji)
                    .font(.system(size: cell * 3.2))
                    .shadow(radius: 6)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .background(
            GeometryReader { proxy in
                Color.clear
                    .onAppear { boardFrame = proxy.frame(in: .named(space)) }
                    .onChange(of: proxy.frame(in: .named(space))) { boardFrame = $0 }
            }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Figur mit \(puzzle.holes.count - placed.count) Lücken")
    }

    private func cellView(color: Color, cell: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
            .fill(color)
            .overlay(
                RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.55), lineWidth: 2)
            )
            .frame(width: cell, height: cell)
    }

    // MARK: - Steine

    private func tray(_ puzzle: BlockPuzzle, boardCell: CGFloat, width: CGFloat) -> some View {
        let open = puzzle.pieces.filter { !placed.values.contains($0.id) }
        // Bis zu sieben Steine: ab fünf in vier Spalten und kleiner, damit alles auf den Bildschirm passt.
        let columnCount = puzzle.pieces.count > 4 ? 4 : min(3, max(puzzle.pieces.count, 1))
        let cell = min(boardCell * trayFactor, (width - 10 * CGFloat(columnCount - 1) - 12 * CGFloat(columnCount)) / CGFloat(4 * columnCount))
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: columnCount)
        return LazyVGrid(columns: columns, spacing: 14) {
            ForEach(open) { piece in
                let shape = piece.base.rotated(rotations[piece.id] ?? piece.rotation)
                let isDragging = dragging == piece.id
                BlockShapeView(shape: shape, color: piece.color, cell: cell)
                    .padding(6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(hint?.piece == piece.id ? Color.yellow : Color.clear, lineWidth: 4)
                    )
                    .scaleEffect(isDragging ? boardCell / cell : 1)
                    .offset(isDragging ? dragOffset : .zero)
                    .zIndex(isDragging ? 1 : 0)
                    .frame(height: cell * 4 + 12)
                    .contentShape(Rectangle())
                    .onTapGesture { rotate(piece) }
                    .gesture(
                        DragGesture(minimumDistance: 6, coordinateSpace: .named(space))
                            .onChanged { value in
                                dragging = piece.id
                                dragOffset = value.translation
                            }
                            .onEnded { value in
                                drop(piece, shape: shape, at: value.location, in: puzzle)
                                withAnimation(.spring(response: 0.3)) {
                                    dragging = nil
                                    dragOffset = .zero
                                }
                            }
                    )
                    .accessibilityLabel("Baustein")
                    .accessibilityHint("Antippen dreht den Baustein")
            }
        }
        .disabled(solved)
    }

    // MARK: - Ablauf

    private func start() {
        level = progress.level(for: game)
        puzzles = BlockPuzzles.round(level: level)
        index = 0
        firstTryCount = 0
        resetPuzzleState()
        withAnimation { finished = false }
        showTapArea = true
        Speaker.shared.say(instruction(for: 0))
    }

    private func resetPuzzleState() {
        placed = [:]
        rotations = [:]
        mistakesInPuzzle = 0
        hint = nil
        solved = false
    }

    private func instruction(for puzzleIndex: Int) -> String {
        var text = BlockPuzzles.instruction
        if BlockPuzzles.level(level).extraPiece { text += " \(BlockPuzzles.oddOneOut)" }
        if puzzleIndex == 0, let tapHint = game.tapHint { text += " \(tapHint)" }
        return text
    }

    private func repeatInstruction() {
        guard puzzle != nil, !solved else { return }
        Speaker.shared.say(instruction(for: index))
    }

    private func rotate(_ piece: BlockPiece) {
        guard !solved else { return }
        withAnimation { showTapArea = false }
        Haptics.soft()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            rotations[piece.id] = (rotations[piece.id] ?? piece.rotation) + 1
        }
    }

    private func drop(_ piece: BlockPiece, shape: BlockShape, at location: CGPoint, in puzzle: BlockPuzzle) {
        guard !solved, boardFrame.width > 0 else { return }
        withAnimation { showTapArea = false }
        let cell = boardFrame.width / CGFloat(puzzle.figure.columns)
        let point = CGPoint(x: (location.x - boardFrame.minX) / cell, y: (location.y - boardFrame.minY) / cell)

        // Die Lücke unter dem Finger – oder die nächstgelegene, wenn der Finger knapp daneben ist.
        let openHoles = puzzle.holes.filter { placed[$0.id] == nil }
        let nearest = openHoles
            .map { hole -> (hole: BlockHole, distance: CGFloat) in
                let distance = hole.cells.map { hypot(CGFloat($0.x) + 0.5 - point.x, CGFloat($0.y) + 0.5 - point.y) }.min() ?? .infinity
                return (hole, distance)
            }
            .min { $0.distance < $1.distance }
        guard let target = nearest, target.distance < 1.6 else { return } // Daneben losgelassen: Stein fliegt zurück.

        if shape == target.hole.shape {
            Haptics.success()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                placed[target.hole.id] = piece.id
                hint = nil
            }
            if placed.count == puzzle.holes.count {
                if mistakesInPuzzle == 0 { firstTryCount += 1 }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { solved = true }
                Speaker.shared.say("\(Phrases.praise(afterMistakes: mistakesInPuzzle > 0)) \(puzzle.figure.name)")
            } else {
                Speaker.shared.say(BlockPuzzles.fits)
            }
            return
        }

        mistakesInPuzzle += 1
        Haptics.soft()
        var feedback = target.hole.shape.matchesWhenRotated(shape) ? BlockPuzzles.rotate : BlockPuzzles.doesNotFit
        if mistakesInPuzzle >= 2, hint == nil, let help = helpfulPair(in: puzzle) {
            withAnimation(.easeInOut) { hint = help }
            feedback += " \(Lines.hint)"
        }
        Speaker.shared.say(feedback)
    }

    /// Eine offene Lücke und ein Stein, der hineinpasst (ggf. nach Drehen).
    private func helpfulPair(in puzzle: BlockPuzzle) -> (hole: UUID, piece: UUID)? {
        let openPieces = puzzle.pieces.filter { !placed.values.contains($0.id) && $0.fitsSomewhere }
        for hole in puzzle.holes where placed[hole.id] == nil {
            if let piece = openPieces.first(where: { hole.shape.matchesWhenRotated($0.base) }) {
                return (hole.id, piece.id)
            }
        }
        return nil
    }

    private func advance() {
        if index + 1 < puzzles.count {
            withAnimation(.easeInOut) {
                index += 1
                resetPuzzleState()
            }
            Speaker.shared.say(instruction(for: index))
        } else {
            progress.completeRound(for: game, result: RoundResult(firstTry: firstTryCount, total: puzzles.count))
            withAnimation(.spring()) { finished = true }
        }
    }
}

/// Ein Tetris-Stein aus Kästchen.
struct BlockShapeView: View {
    let shape: BlockShape
    let color: Color
    let cell: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(shape.cells), id: \.self) { position in
                RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                    .fill(color)
                    .overlay(
                        RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.6), lineWidth: 2)
                    )
                    .frame(width: cell, height: cell)
                    .offset(x: CGFloat(position.x) * cell, y: CGFloat(position.y) * cell)
            }
        }
        .frame(width: CGFloat(shape.width) * cell, height: CGFloat(shape.height) * cell, alignment: .topLeading)
    }
}
