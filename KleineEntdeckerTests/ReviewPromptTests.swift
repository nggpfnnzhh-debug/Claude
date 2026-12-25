import XCTest
@testable import KleineEntdecker

final class ReviewPromptTests: XCTestCase {
    func testNeverOnFirstVisit() {
        XCTAssertFalse(ReviewPrompt.shouldAsk(visits: 1, stars: 50, lastAskedVersion: nil, currentVersion: "2.3"))
        XCTAssertFalse(ReviewPrompt.shouldAsk(visits: 2, stars: 50, lastAskedVersion: nil, currentVersion: "2.3"))
    }

    func testOnlyAfterSomePlaying() {
        XCTAssertFalse(ReviewPrompt.shouldAsk(visits: 5, stars: 2, lastAskedVersion: nil, currentVersion: "2.3"))
        XCTAssertTrue(ReviewPrompt.shouldAsk(visits: 3, stars: 5, lastAskedVersion: nil, currentVersion: "2.3"))
    }

    func testAtMostOncePerVersion() {
        XCTAssertFalse(ReviewPrompt.shouldAsk(visits: 9, stars: 50, lastAskedVersion: "2.3", currentVersion: "2.3"))
        XCTAssertTrue(ReviewPrompt.shouldAsk(visits: 9, stars: 50, lastAskedVersion: "2.2.1", currentVersion: "2.3"))
    }
}
