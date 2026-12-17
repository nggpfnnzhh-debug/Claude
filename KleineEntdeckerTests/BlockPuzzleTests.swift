import XCTest
@testable import KleineEntdecker

final class BlockPuzzleTests: XCTestCase {
    func testEveryFigureCanBeBuiltOnEveryLevel() {
        for figure in BlockPuzzles.figures {
            XCTAssertEqual(Set(figure.rows.map(\.count)).count, 1, "\(figure.name): ungleich lange Zeilen")
            for level in 0...2 {
                for _ in 0..<10 {
                    guard let puzzle = BlockPuzzles.make(figure: figure, level: level) else {
                        return XCTFail("\(figure.name) Stufe \(level) nicht lösbar")
                    }
                    XCTAssertEqual(puzzle.holes.count, BlockPuzzles.level(level).pieces)
                    // Lücken + fester Teil ergeben genau die Figur, ohne Überschneidung.
                    var all = puzzle.fixed
                    for hole in puzzle.holes {
                        XCTAssertEqual(hole.cells.count, 4)
                        XCTAssertTrue(all.isDisjoint(with: hole.cells))
                        all.formUnion(hole.cells)
                    }
                    XCTAssertEqual(all, figure.cells)
                }
            }
        }
    }

    func testHigherLevelsAlwaysFillARound() {
        XCTAssertEqual(Game.blocks.maxLevel, BlockPuzzles.levels.count - 1)
        for level in 0...Game.blocks.maxLevel {
            for _ in 0..<5 {
                let round = BlockPuzzles.round(level: level)
                XCTAssertEqual(round.count, BlockPuzzles.puzzlesPerRound, "Stufe \(level)")
                XCTAssertTrue(round.allSatisfy { $0.holes.count == BlockPuzzles.level(level).pieces })
            }
        }
    }

    func testEveryHoleHasAMatchingPiece() {
        for level in 0...Game.blocks.maxLevel {
            for puzzle in BlockPuzzles.round(level: level) {
                let fitting = puzzle.pieces.filter(\.fitsSomewhere)
                XCTAssertEqual(fitting.count, puzzle.holes.count)
                for hole in puzzle.holes {
                    XCTAssertTrue(fitting.contains { hole.shape.matchesWhenRotated($0.base) })
                }
                if level == 0 {
                    // Stufe 0: Steine liegen schon richtig.
                    XCTAssertTrue(fitting.allSatisfy { piece in puzzle.holes.contains { $0.shape == piece.shape } })
                }
                if BlockPuzzles.level(level).extraPiece {
                    let extra = puzzle.pieces.filter { !$0.fitsSomewhere }
                    XCTAssertEqual(extra.count, 1)
                    for hole in puzzle.holes {
                        XCTAssertFalse(hole.shape.matchesWhenRotated(extra[0].base), "Der Extra-Stein darf nirgends passen")
                    }
                }
            }
        }
    }

    func testRotation() {
        let l = Tetromino.l.shape
        XCTAssertEqual(l.rotated(4), l)
        XCTAssertNotEqual(l.rotated(1), l)
        XCTAssertEqual(Tetromino.o.shape.allRotations.count, 1)
        XCTAssertEqual(Tetromino.i.shape.allRotations.count, 2)
        XCTAssertEqual(Tetromino.t.shape.allRotations.count, 4)
    }
}
