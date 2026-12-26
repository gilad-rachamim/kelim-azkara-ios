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

    /// 5804–5809: הלוח של אפל טועה ב-5806–5807. הערכים מ-hebcal
    func testFarYearsMonths() {
        let months: [(Int, Int, String, Int)] = [(5804,7,"2043-10-5",30), (5804,8,"2043-11-4",29), (5804,9,"2043-12-3",29), (5804,10,"2044-1-1",29), (5804,11,"2044-1-30",30), (5804,12,"2044-2-29",29), (5804,1,"2044-3-29",30), (5804,2,"2044-4-28",29), (5804,3,"2044-5-27",30), (5804,4,"2044-6-26",29), (5804,5,"2044-7-25",30), (5804,6,"2044-8-24",29), (5805,7,"2044-9-22",30), (5805,8,"2044-10-22",30), (5805,9,"2044-11-21",30), (5805,10,"2044-12-21",29), (5805,11,"2045-1-19",30), (5805,12,"2045-2-18",29), (5805,1,"2045-3-19",30), (5805,2,"2045-4-18",29), (5805,3,"2045-5-17",30), (5805,4,"2045-6-16",29), (5805,5,"2045-7-15",30), (5805,6,"2045-8-14",29), (5806,7,"2045-9-12",30), (5806,8,"2045-10-12",29), (5806,9,"2045-11-10",30), (5806,10,"2045-12-10",29), (5806,11,"2046-1-8",30), (5806,12,"2046-2-7",30), (5806,13,"2046-3-9",29), (5806,1,"2046-4-7",30), (5806,2,"2046-5-7",29), (5806,3,"2046-6-5",30), (5806,4,"2046-7-5",29), (5806,5,"2046-8-3",30), (5806,6,"2046-9-2",29), (5807,7,"2046-10-1",30), (5807,8,"2046-10-31",30), (5807,9,"2046-11-30",30), (5807,10,"2046-12-30",29), (5807,11,"2047-1-28",30), (5807,12,"2047-2-27",29), (5807,1,"2047-3-28",30), (5807,2,"2047-4-27",29), (5807,3,"2047-5-26",30), (5807,4,"2047-6-25",29), (5807,5,"2047-7-24",30), (5807,6,"2047-8-23",29), (5808,7,"2047-9-21",30), (5808,8,"2047-10-21",29), (5808,9,"2047-11-19",29), (5808,10,"2047-12-18",29), (5808,11,"2048-1-16",30), (5808,12,"2048-2-15",29), (5808,1,"2048-3-15",30), (5808,2,"2048-4-14",29), (5808,3,"2048-5-13",30), (5808,4,"2048-6-12",29), (5808,5,"2048-7-11",30), (5808,6,"2048-8-10",29), (5809,7,"2048-9-8",30), (5809,8,"2048-10-8",29), (5809,9,"2048-11-6",30), (5809,10,"2048-12-6",29), (5809,11,"2049-1-4",30), (5809,12,"2049-2-3",30), (5809,13,"2049-3-5",29), (5809,1,"2049-4-3",30), (5809,2,"2049-5-3",29), (5809,3,"2049-6-1",30), (5809,4,"2049-7-1",29), (5809,5,"2049-7-30",30), (5809,6,"2049-8-29",29)]
        for (y, m, g, n) in months {
            let first = Hebrew.date(HDate(d: 1, m: m, y: y))
            XCTAssertEqual(greg(first), g, "1/\(m)/\(y)")
            XCTAssertEqual(Hebrew.daysInMonth(m, y), n, "days \(m)/\(y)")
            XCTAssertEqual(Hebrew.hdate(first), HDate(d: 1, m: m, y: y), "back \(g)")
            XCTAssertEqual(Hebrew.hdate(Hebrew.addDays(first, n - 1)), HDate(d: n, m: m, y: y), "last \(m)/\(y)")
        }
    }

    func testFarYearsYahrzeit() {
        let cases: [(Int, Int, Int, Int, String)] = [(30,8,5785,5806,"2045-11-9"), (30,8,5785,5807,"2046-11-29"), (30,8,5785,5808,"2047-11-18"), (30,8,5805,5806,"2045-11-9"), (30,8,5805,5807,"2046-11-29"), (30,8,5805,5808,"2047-11-18"), (30,9,5785,5806,"2045-12-9"), (30,9,5785,5807,"2046-12-29"), (30,9,5785,5808,"2047-12-18"), (30,9,5805,5806,"2045-12-9"), (30,9,5805,5807,"2046-12-29"), (30,9,5805,5808,"2047-12-18"), (1,1,5785,5806,"2046-4-7"), (1,1,5785,5807,"2047-3-28"), (1,1,5785,5808,"2048-3-15"), (1,1,5805,5806,"2046-4-7"), (1,1,5805,5807,"2047-3-28"), (1,1,5805,5808,"2048-3-15"), (10,7,5785,5806,"2045-9-21"), (10,7,5785,5807,"2046-10-10"), (10,7,5785,5808,"2047-9-30"), (10,7,5805,5806,"2045-9-21"), (10,7,5805,5807,"2046-10-10"), (10,7,5805,5808,"2047-9-30")]
        for (d, m, y, hy, g) in cases {
            let o = Yahrzeit.occurrence(Person(name: "א", d: d, m: m, year: y), year: hy)
            XCTAssertEqual(o.map { greg($0.date) }, g, "\(d)/\(m)/\(y) in \(hy)")
        }
    }
}
