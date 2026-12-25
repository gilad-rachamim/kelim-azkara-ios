import XCTest
@testable import Azkara

/// הערכים הצפויים נלקחו מממיר התאריכים של hebcal.com
final class AzkaraTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    private func greg(_ d: Date) -> String {
        let c = Hebrew.gregorian.dateComponents([.year, .month, .day], from: d)
        return "\(c.year!)-\(c.month!)-\(c.day!)"
    }

    func testHebrewToGregorian() {
        let cases: [(Int, Int, Int, String)] = [
            (10, 10, 5787, "2026-12-20"), (1, 11, 5787, "2027-1-9"), (15, 12, 5787, "2027-2-22"), (15, 13, 5787, "2027-3-24"),
            (15, 12, 5788, "2028-3-13"), (25, 9, 5786, "2025-12-15"), (10, 8, 5788, "2027-11-10"), (30, 8, 5788, "2027-11-30"),
            (30, 12, 5784, "2024-3-10"), (10, 10, 5790, "2029-12-16"), (15, 1, 5787, "2027-4-22")]
        for (d, m, y, g) in cases {
            let date = Hebrew.date(HDate(d: d, m: m, y: y))
            XCTAssertEqual(greg(date), g, "\(d)/\(m)/\(y)")
            XCTAssertEqual(Hebrew.hdate(date), HDate(d: d, m: m, y: y), "back \(g)")
        }
    }

    func testGematriya() {
        XCTAssertEqual(Hebrew.gematriya(15), "ט״ו")
        XCTAssertEqual(Hebrew.gematriya(16), "ט״ז")
        XCTAssertEqual(Hebrew.gematriya(30), "ל׳")
        XCTAssertEqual(Hebrew.gematriya(5787), "תשפ״ז")
    }

    func testDateRules() {
        // ל׳ בחשוון תשפ״ח; בתשפ״ט אין ל׳ בחשוון, וגם לא בשנה שאחרי הפטירה
        XCTAssertEqual(Yahrzeit.byYear(HDate(d: 30, m: 8, y: 5788), target: 5789), HDate(d: 29, m: 8, y: 5789))
        // ל׳ באדר א׳ תשפ״ד; בשנה פשוטה: ל׳ בשבט
        XCTAssertEqual(Yahrzeit.byYear(HDate(d: 30, m: 12, y: 5784), target: 5785), HDate(d: 30, m: 11, y: 5785))
        // אדר ב׳ בשנה פשוטה: אדר
        XCTAssertEqual(Yahrzeit.byYear(HDate(d: 10, m: 13, y: 5784), target: 5785), HDate(d: 10, m: 12, y: 5785))
        XCTAssertNil(Yahrzeit.byYear(HDate(d: 1, m: 7, y: 5787), target: 5787))
    }

    func testElevenMonthsMorocco() {
        let p = Person(name: "א", d: 10, m: 10, year: 5787, minhag: .morocco)
        XCTAssertEqual(Yahrzeit.elevenMonths(p).map(greg), "2027-11-10")
        XCTAssertNil(Yahrzeit.elevenMonths(Person(name: "א", d: 10, m: 10, year: 5787)))
    }

    func testTodayFollowsPhoneDate() {
        let instant = ISO8601DateFormatter().date(from: "2027-01-08T22:30:00Z")!
        XCTAssertEqual(greg(Hebrew.utcNoon(of: instant, in: TimeZone(identifier: "Asia/Jerusalem")!)), "2027-1-9")
        XCTAssertEqual(greg(Hebrew.utcNoon(of: instant, in: TimeZone(identifier: "America/New_York")!)), "2027-1-8")
    }
}
