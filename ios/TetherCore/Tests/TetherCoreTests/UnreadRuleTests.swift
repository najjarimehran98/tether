import XCTest
@testable import TetherCore

/// Which texts count as unread on a client: only those that arrived after it was first linked (the same cases as the
/// Android client's PortedRulesTest).
final class UnreadRuleTests: XCTestCase {
    private func sms(id: Int64 = 10, date: Int64 = 2_000, box: Int = 1, read: Bool = false) -> Sms {
        Sms(id: id, thread: 1, addr: "+10000000001", body: "", date: date, box: box, read: read)
    }

    func testAnUnreadTextAfterLinkingCounts() {
        XCTAssertTrue(UnreadRule.counts(sms(date: 2_000), seen: 0, since: 1_000))
        XCTAssertTrue(UnreadRule.counts(sms(date: 1_000), seen: 0, since: 1_000), "at the link moment itself")
    }

    func testTextsFromBeforeLinkingNeverCount() {
        XCTAssertFalse(UnreadRule.counts(sms(date: 999), seen: 0, since: 1_000))
    }

    func testReadOutgoingAndAlreadySeenTextsNeverCount() {
        XCTAssertFalse(UnreadRule.counts(sms(read: true), seen: 0, since: 1_000))
        XCTAssertFalse(UnreadRule.counts(sms(box: 2), seen: 0, since: 1_000))
        XCTAssertFalse(UnreadRule.counts(sms(id: 10), seen: 10, since: 1_000))
        XCTAssertTrue(UnreadRule.counts(sms(id: 11), seen: 10, since: 1_000))
    }

    func testNoLinkMomentKeepsTodaysRule() {
        XCTAssertTrue(UnreadRule.counts(sms(date: 1), seen: 0, since: nil))
    }
}
