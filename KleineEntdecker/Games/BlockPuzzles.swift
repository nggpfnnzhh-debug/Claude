import SwiftUI

/// „Huhus Bausteine“: Tetris ohne Fallen und ohne Zeit. Eine Figur hat Lücken in Form von
/// Tetris-Steinen; das Kind zieht die passenden Steine hinein und dreht sie bei Bedarf.

struct GridCell: Hashable {
    let x: Int
    let y: Int
}

/// Eine Form aus Kästchen, immer so verschoben, dass sie oben links bei (0, 0) beginnt.
struct BlockShape: Hashable {
    let cells: Set<GridCell>

    init<S: Sequence>(_ cells: S) where S.Element == GridCell {
        let list = Array(cells)
        let minX = list.map(\.x).min() ?? 0
        let minY = list.map(\.y).min() ?? 0
        self.cells = Set(list.map { GridCell(x: $0.x - minX, y: $0.y - minY) })
    }

    var width: Int { (cells.map(\.x).max() ?? 0) + 1 }
    var height: Int { (cells.map(\.y).max() ?? 0) + 1 }

    /// Um 90 Grad im Uhrzeigersinn gedreht.
    var rotatedOnce: BlockShape {
        let maxY = height - 1
        return BlockShape(cells.map { GridCell(x: maxY - $0.y, y: $0.x) })
    }

    func rotated(_ times: Int) -> BlockShape {
        (0..<((times % 4 + 4) % 4)).reduce(self) { shape, _ in shape.rotatedOnce }
    }

    /// Alle vier Drehungen (bei symmetrischen Steinen weniger verschiedene).
    var allRotations: Set<BlockShape> {
        Set((0..<4).map { rotated($0) })
    }

    /// Gleiche Form, egal wie gedreht.
    func matchesWhenRotated(_ other: BlockShape) -> Bool {
        allRotations.contains(other)
    }
}

enum Tetromino: CaseIterable {
    case i, o, t, s, z, l, j

    var shape: BlockShape {
        let points: [(Int, Int)]
        switch self {
        case .i: points = [(0, 0), (1, 0), (2, 0), (3, 0)]
        case .o: points = [(0, 0), (1, 0), (0, 1), (1, 1)]
        case .t: points = [(0, 0), (1, 0), (2, 0), (1, 1)]
        case .s: points = [(1, 0), (2, 0), (0, 1), (1, 1)]
        case .z: points = [(0, 0), (1, 0), (1, 1), (2, 1)]
        case .l: points = [(0, 0), (0, 1), (0, 2), (1, 2)]
        case .j: points = [(1, 0), (1, 1), (1, 2), (0, 2)]
        }
        return BlockShape(points.map { GridCell(x: $0.0, y: $0.1) })
    }
}

struct BlockFigure {
    let name: String
    let emoji: String
    let color: Color
    /// `#` gehört zur Figur, `.` ist leer.
    let rows: [String]

    var cells: Set<GridCell> {
        var result = Set<GridCell>()
        for (y, row) in rows.enumerated() {
            for (x, character) in row.enumerated() where character == "#" {
                result.insert(GridCell(x: x, y: y))
            }
        }
        return result
    }

    var columns: Int { rows.map(\.count).max() ?? 0 }
}

struct BlockHole: Identifiable {
    let id = UUID()
    let cells: Set<GridCell>
    var shape: BlockShape { BlockShape(cells) }
}

struct BlockPiece: Identifiable {
    let id = UUID()
    /// Die Form in der Lage, in der sie in ihre Lücke passt.
    let base: BlockShape
    var rotation: Int
    let color: Color
    /// `false` für den Stein, der nirgends passt (höchste Stufe).
    let fitsSomewhere: Bool

    var shape: BlockShape { base.rotated(rotation) }
}

struct BlockPuzzle: Identifiable {
    let id = UUID()
    let figure: BlockFigure
    let fixed: Set<GridCell>
    let holes: [BlockHole]
    let pieces: [BlockPiece]
}

enum BlockPuzzles {
    static let instruction = "Füll die Lücken mit den Bausteinen!"
    static let oddOneOut = "Ein Baustein passt nirgends!"
    static let fits = "Passt!"
    static let rotate = "Dreh den Baustein! Tipp ihn an."
    static let doesNotFit = "Der passt hier nicht. Probier einen anderen!"
    static let puzzlesPerRound = 3

    static let figures: [BlockFigure] = [
        .init(name: "Ein Haus!", emoji: "🏠", color: Color(red: 0.90, green: 0.40, blue: 0.35),
              rows: ["...#...", "..###..", ".#####.", "#######", ".#####.", ".##.##.", ".##.##."]),
        .init(name: "Ein Baum!", emoji: "🌳", color: Color(red: 0.30, green: 0.65, blue: 0.35),
              rows: ["..###..", ".#####.", "#######", "#######", ".#####.", "..###..", "..###.."]),
        .init(name: "Eine Rakete!", emoji: "🚀", color: Color(red: 0.45, green: 0.50, blue: 0.85),
              rows: ["...#...", "..###..", "..###..", "..###..", ".#####.", "#######", "##...##"]),
        .init(name: "Ein Herz!", emoji: "❤️", color: Color(red: 0.90, green: 0.30, blue: 0.40),
              rows: [".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."]),
        .init(name: "Ein Schiff!", emoji: "⛵", color: Color(red: 0.25, green: 0.55, blue: 0.80),
              rows: ["...#...", "..##...", ".###...", "####...", "#######", ".#####.", "..###.."]),
        .init(name: "Ein Pilz!", emoji: "🍄", color: Color(red: 0.85, green: 0.35, blue: 0.30),
              rows: ["..###..", ".#####.", "#######", "#######", "..###..", "..###..", "..###.."]),
        .init(name: "Eine Burg!", emoji: "🏰", color: Color(red: 0.60, green: 0.55, blue: 0.50),
              rows: ["#.#.#.#", "#######", "#######", "#######", "#######", "##...##", "##...##"]),
        .init(name: "Ein Auto!", emoji: "🚗", color: Color(red: 0.95, green: 0.55, blue: 0.20),
              rows: ["..###..", ".#####.", "#######", "#######", "#######", ".#...#."]),
        .init(name: "Eine Katze!", emoji: "🐱", color: Color(red: 0.95, green: 0.65, blue: 0.25),
              rows: ["#.....#", "##...##", "#######", "#######", "#######", ".#####.", "..###.."]),
        .init(name: "Ein Fisch!", emoji: "🐟", color: Color(red: 0.20, green: 0.65, blue: 0.75),
              rows: ["#..##..", "##.####", "#######", "##.####", "#..##.."]),
        .init(name: "Ein Tannenbaum!", emoji: "🌲", color: Color(red: 0.15, green: 0.50, blue: 0.30),
              rows: ["...#...", "..###..", ".#####.", "..###..", ".#####.", "#######", "...#..."]),
        .init(name: "Ein Schneemann!", emoji: "⛄", color: Color(red: 0.55, green: 0.70, blue: 0.90),
              rows: ["..###..", "..###..", "..###..", ".#####.", "#######", "#######", ".#####."]),
        .init(name: "Eine Eule!", emoji: "🦉", color: Color(red: 0.60, green: 0.45, blue: 0.35),
              rows: ["##...##", "#######", "#######", "#######", "#######", ".#####.", "..#.#.."]),
    ]

    private static let pieceColors: [Color] = [
        Color(red: 0.95, green: 0.35, blue: 0.35), Color(red: 0.25, green: 0.55, blue: 0.95),
        Color(red: 0.98, green: 0.75, blue: 0.15), Color(red: 0.30, green: 0.75, blue: 0.40),
        Color(red: 0.65, green: 0.40, blue: 0.90), Color(red: 0.98, green: 0.55, blue: 0.20),
        Color(red: 0.15, green: 0.70, blue: 0.70),
    ]

    /// Schwierigkeitsstufen – die App steigert sie automatisch, wenn es gut klappt.
    struct Level {
        enum Rotation { case none, one, all }
        let pieces: Int
        let rotation: Rotation
        /// Ein zusätzlicher Stein, der nirgends passt.
        let extraPiece: Bool
        /// Lücken möglichst getrennt halten. Auf der höchsten Stufe dürfen sie sich berühren –
        /// dann muss das Kind selbst herausfinden, wie die große Lücke aufgeteilt ist.
        let separated: Bool
    }

    static let levels: [Level] = [
        Level(pieces: 2, rotation: .none, extraPiece: false, separated: true),
        Level(pieces: 3, rotation: .one, extraPiece: false, separated: true),
        Level(pieces: 4, rotation: .all, extraPiece: false, separated: true),
        Level(pieces: 4, rotation: .all, extraPiece: true, separated: true),
        Level(pieces: 5, rotation: .all, extraPiece: true, separated: true),
        Level(pieces: 6, rotation: .all, extraPiece: true, separated: false),
    ]

    static func level(_ index: Int) -> Level {
        levels[min(max(index, 0), levels.count - 1)]
    }

    static func round(level: Int) -> [BlockPuzzle] {
        // Große Stufen passen nicht in jede Figur – dann einfach die nächste nehmen.
        var puzzles: [BlockPuzzle] = []
        for figure in figures.shuffled() where puzzles.count < puzzlesPerRound {
            if let puzzle = make(figure: figure, level: level) { puzzles.append(puzzle) }
        }
        return puzzles
    }

    static func make(figure: BlockFigure, level levelIndex: Int) -> BlockPuzzle? {
        let level = level(levelIndex)
        guard let holes = carveHoles(in: figure.cells, count: level.pieces, preferSeparated: level.separated) else { return nil }
        let colors = pieceColors.shuffled()

        var pieces = holes.enumerated().map { index, hole in
            BlockPiece(base: hole.shape, rotation: 0, color: colors[index % colors.count], fitsSomewhere: true)
        }
        switch level.rotation {
        case .none:
            break
        case .one:
            // Genau ein Stein muss gedreht werden – einer, bei dem man die Drehung auch sieht.
            if let index = pieces.indices.filter({ pieces[$0].base.allRotations.count > 1 }).randomElement() {
                let turns = pieces[index].base.allRotations.count == 2 ? 1 : Int.random(in: 1...3)
                pieces[index].rotation = turns
            }
        case .all:
            for index in pieces.indices { pieces[index].rotation = Int.random(in: 0...3) }
        }
        if level.extraPiece {
            let holeShapes = holes.map(\.shape)
            let others = Tetromino.allCases.map(\.shape).filter { candidate in
                !holeShapes.contains { $0.matchesWhenRotated(candidate) }
            }
            if let extra = others.randomElement() {
                pieces.append(BlockPiece(base: extra, rotation: Int.random(in: 0...3),
                                         color: colors[pieces.count % colors.count], fitsSomewhere: false))
            }
        }

        var fixed = figure.cells
        holes.forEach { fixed.subtract($0.cells) }
        return BlockPuzzle(figure: figure, fixed: fixed, holes: holes, pieces: pieces.shuffled())
    }

    /// Schneidet zufällig Tetris-Steine aus der Figur aus – möglichst lauter verschiedene Formen und
    /// so, dass sich zwei Lücken nicht berühren (sonst verschwimmen sie zu einem großen Loch).
    static func carveHoles(in cells: Set<GridCell>, count: Int, preferSeparated: Bool = true) -> [BlockHole]? {
        if preferSeparated, let holes = carveHoles(in: cells, count: count, separated: true) { return holes }
        return carveHoles(in: cells, count: count, separated: false)
    }

    private static func carveHoles(in cells: Set<GridCell>, count: Int, separated: Bool) -> [BlockHole]? {
        let placements: [(type: Tetromino, cells: Set<GridCell>)] = Tetromino.allCases.flatMap { type in
            type.shape.allRotations.flatMap { shape in
                cells.compactMap { origin -> (type: Tetromino, cells: Set<GridCell>)? in
                    let placed = Set(shape.cells.map { GridCell(x: $0.x + origin.x, y: $0.y + origin.y) })
                    return placed.isSubset(of: cells) ? (type, placed) : nil
                }
            }
        }
        for _ in 0..<(separated ? 80 : 150) {
            var available = cells
            var touching = Set<GridCell>()
            var used: Set<Tetromino> = []
            var holes: [BlockHole] = []
            for _ in 0..<count {
                let possible = placements.filter { $0.cells.isSubset(of: available) && (!separated || $0.cells.isDisjoint(with: touching)) }
                let fresh = possible.filter { !used.contains($0.type) }
                guard let choice = (fresh.isEmpty ? possible : fresh).randomElement() else { break }
                holes.append(BlockHole(cells: choice.cells))
                used.insert(choice.type)
                available.subtract(choice.cells)
                for cell in choice.cells {
                    touching.formUnion([GridCell(x: cell.x + 1, y: cell.y), GridCell(x: cell.x - 1, y: cell.y),
                                        GridCell(x: cell.x, y: cell.y + 1), GridCell(x: cell.x, y: cell.y - 1)])
                }
            }
            if holes.count == count { return holes }
        }
        return nil
    }

    /// Alle Sätze, die das Spiel sprechen kann (für Tests und Vertonung).
    static var allTexts: [String] {
        [instruction, oddOneOut, fits, rotate, doesNotFit] + figures.map(\.name)
    }
}
