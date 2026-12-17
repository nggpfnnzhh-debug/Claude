import XCTest
@testable import KleineEntdecker

final class HuhuTipTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: "HuhuTipTests")
        defaults.removePersistentDomain(forName: "HuhuTipTests")
    }

    func testPrefersGamesNotPlayedForLongAndNeverTheLastOne() {
        let progress = ProgressStore(defaults: defaults)
        let now = Date()
        // Alle Spiele heute gespielt – nur die Uhr vor zehn Tagen, Zählen gerade eben.
        for game in Game.allCases { progress.markPlayed(game, at: now.addingTimeInterval(-3600)) }
        progress.markPlayed(.clock, at: now.addingTimeInterval(-10 * 86_400))
        progress.markPlayed(.counting, at: now)
        for _ in 0..<20 {
            XCTAssertEqual(HuhuTip.choose(progress: progress, now: now), .clock)
        }

        // Das zuletzt gespielte Spiel wird nie vorgeschlagen.
        let fresh = ProgressStore(defaults: UserDefaults(suiteName: "HuhuTipTests2")!)
        fresh.markPlayed(.rhymes, at: now)
        for _ in 0..<50 {
            XCTAssertNotEqual(HuhuTip.choose(progress: fresh, now: now), .rhymes)
        }
    }

    func testOneTipPerDayUntilDone() {
        let progress = ProgressStore(defaults: defaults)
        let now = Date()
        let first = HuhuTip.today(progress: progress, defaults: defaults, now: now)
        XCTAssertNotNil(first)
        XCTAssertEqual(HuhuTip.today(progress: progress, defaults: defaults, now: now.addingTimeInterval(60)), first)
        HuhuTip.markDone(defaults: defaults)
        XCTAssertNil(HuhuTip.today(progress: progress, defaults: defaults, now: now.addingTimeInterval(120)))
        // Am nächsten Tag gibt es einen neuen Tipp.
        XCTAssertNotNil(HuhuTip.today(progress: progress, defaults: defaults, now: now.addingTimeInterval(86_400 + 60)))
    }
}
