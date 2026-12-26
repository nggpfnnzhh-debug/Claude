import XCTest
@testable import KleineEntdecker

final class ParentOverviewTests: XCTestCase {
    private var defaults: UserDefaults!
    private var progress: ProgressStore!
    private let calendar = Calendar(identifier: .gregorian)

    override func setUp() {
        defaults = UserDefaults(suiteName: "ParentOverviewTests")
        defaults.removePersistentDomain(forName: "ParentOverviewTests")
        progress = ProgressStore(defaults: defaults)
    }

    private func date(_ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    func testPlayedText() {
        let now = date(3, 10)
        XCTAssertEqual(ParentOverview.playedText(nil, now: now, calendar: calendar), "noch nie")
        XCTAssertEqual(ParentOverview.playedText(date(3, 10, hour: 8), now: now, calendar: calendar), "heute")
        XCTAssertEqual(ParentOverview.playedText(date(3, 9, hour: 23), now: now, calendar: calendar), "gestern")
        XCTAssertEqual(ParentOverview.playedText(date(3, 6), now: now, calendar: calendar), "vor 4 Tagen")
    }

    func testPlayedTodayNewestFirst() {
        let now = date(3, 10, hour: 18)
        progress.markPlayed(.colors, at: date(3, 10, hour: 9))
        progress.markPlayed(.counting, at: date(3, 10, hour: 17))
        progress.markPlayed(.shapes, at: date(3, 9))
        XCTAssertEqual(ParentOverview.playedToday(progress, now: now, calendar: calendar), [.counting, .colors])
    }

    func testGamesListedOnceNewestFirst() {
        progress.markPlayed(.memory, at: date(3, 1))
        progress.markPlayed(.clock, at: date(3, 2))
        let games = ParentOverview.gamesByLastPlayed(progress)
        XCTAssertEqual(games.count, Game.allCases.count)
        XCTAssertEqual(Set(games), Set(Game.allCases))
        XCTAssertEqual(Array(games.prefix(2)), [.clock, .memory])
        // Nie gespielte Spiele behalten die Reihenfolge des Startbildschirms.
        XCTAssertEqual(Array(games.dropFirst(2)), Game.allCases.filter { $0 != .clock && $0 != .memory })
    }

    func testLevelCountsFromOne() {
        XCTAssertEqual(ParentOverview.levelText(.colors, progress: progress), "Stufe 1 von \(Game.colors.maxLevel + 1)")
        progress.completeRound(for: .colors, result: RoundResult(firstTry: 5, total: 5))
        XCTAssertEqual(ParentOverview.levelText(.colors, progress: progress), "Stufe 2 von \(Game.colors.maxLevel + 1)")
    }

    func testPracticeAndFirstTry() {
        XCTAssertNil(ParentOverview.firstTryText(.letters, progress: progress))
        XCTAssertTrue(ParentOverview.practiceGames(progress).isEmpty)
        progress.completeRound(for: .letters, result: RoundResult(firstTry: 2, total: 5))
        progress.completeRound(for: .letters, result: RoundResult(firstTry: 3, total: 5))
        XCTAssertEqual(ParentOverview.firstTryText(.letters, progress: progress), "5 von 10 Aufgaben")
        XCTAssertEqual(ParentOverview.practiceGames(progress), [.letters])
    }

    func testAdventCalendarOnlyInSeason() {
        XCTAssertFalse(ParentOverview.showsAdventCalendar(at: date(7, 1), calendar: calendar))
        XCTAssertFalse(ParentOverview.showsAdventCalendar(at: date(11, 19), calendar: calendar))
        XCTAssertTrue(ParentOverview.showsAdventCalendar(at: date(11, 20), calendar: calendar))
        XCTAssertTrue(ParentOverview.showsAdventCalendar(at: date(12, 26), calendar: calendar))
        XCTAssertFalse(ParentOverview.showsAdventCalendar(at: date(12, 27), calendar: calendar))
    }
}
