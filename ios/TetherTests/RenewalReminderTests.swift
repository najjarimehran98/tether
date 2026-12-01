import XCTest
@testable import Tether

/// Reminders before a free 7-day signature runs out: 09:00 on each of its last two days, never for longer signatures.
final class RenewalReminderTests: XCTestCase {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func d(_ day: Int, _ hour: Int = 12) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))! }

    func testTwoMorningsBeforeAFreeSignatureRunsOut() {
        let r = RenewalReminder.dates(expiry: d(8, 15), created: d(1, 15), now: d(1, 16), calendar: cal)
        XCTAssertEqual(r, [d(6, 9), d(7, 9)])
    }

    func testPastMorningsAreLeftOut() {
        XCTAssertEqual(RenewalReminder.dates(expiry: d(8, 15), created: d(1, 15), now: d(7, 10), calendar: cal), [])
        XCTAssertEqual(RenewalReminder.dates(expiry: d(8, 15), created: d(1, 15), now: d(6, 10), calendar: cal), [d(7, 9)])
    }

    func testLongSignaturesGetNoReminder() {
        let year = cal.date(from: DateComponents(year: 2027, month: 12, day: 1))!
        XCTAssertEqual(RenewalReminder.dates(expiry: year, created: d(1), now: d(2), calendar: cal), [])
    }

    func testNoProfileNoReminder() {
        XCTAssertEqual(RenewalReminder.dates(expiry: nil, created: nil, now: d(2), calendar: cal), [])
    }

    func testAReminderNeverComesAfterExpiry() {
        // Expiring at 08:00: that morning's 09:00 would be too late, the day before still counts.
        XCTAssertEqual(RenewalReminder.dates(expiry: d(8, 8), created: d(1, 8), now: d(1, 9), calendar: cal), [d(6, 9), d(7, 9)])
    }
}
