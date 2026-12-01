import XCTest
import TetherCore
@testable import Tether

/// Names from the iPhone's own Contacts: they win over the Android phone's, Tether's own copies never count.
final class IPhoneContactsTests: XCTestCase {
    private func c(_ id: String, _ name: String, _ numbers: String...) -> ImportContact {
        ImportContact(id: id, name: name, phones: numbers.map { Phone(n: $0) }, emails: [])
    }

    func testTheIndexIsByMatchKey() {
        let idx = IPhoneContacts.index([c("1", "Sara", "+98 912 345 6789")], excluding: [])
        XCTAssertEqual(idx[PhoneNumber.matchKey("09123456789")], "Sara")
        XCTAssertEqual(idx[PhoneNumber.matchKey("+989123456789")], "Sara")
    }

    func testTethersOwnCopiesNeverCount() {
        let idx = IPhoneContacts.index([c("mine", "Sara", "+10000000001"), c("copy", "Sara (Android)", "+10000000002")], excluding: ["copy"])
        XCTAssertEqual(idx[PhoneNumber.matchKey("+10000000001")], "Sara")
        XCTAssertNil(idx[PhoneNumber.matchKey("+10000000002")])
    }

    func testOneNumberUnderTwoContactsKeepsTheAlphabeticallyFirstName() {
        let idx = IPhoneContacts.index([c("2", "Zed", "+10000000003"), c("1", "Ali", "+10000000003")], excluding: [])
        XCTAssertEqual(idx[PhoneNumber.matchKey("+10000000003")], "Ali")
    }

    func testContactsWithoutANameOrNumberAreSkipped() {
        let idx = IPhoneContacts.index([c("1", "", "+10000000004"), c("2", "Nobody")], excluding: [])
        XCTAssertTrue(idx.isEmpty)
    }

    func testTheIPhonesNameWinsThenTheAndroidPhones() {
        let k = PhoneNumber.matchKey("+10000000005")
        XCTAssertEqual(ContactNames.pick(k, iphone: [k: "iPhone name"], android: [k: "Android name"]), "iPhone name")
        XCTAssertEqual(ContactNames.pick(k, iphone: [:], android: [k: "Android name"]), "Android name")
        XCTAssertNil(ContactNames.pick(k, iphone: [:], android: [:]))
    }
}
