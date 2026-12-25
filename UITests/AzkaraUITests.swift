import XCTest

/// משתמש בישראל, "עכשיו" קבוע: יום שישי 8.1.2027, 10:00 (כ״ט בטבת תשפ״ז).
/// הערכים הצפויים נבדקו מול ממיר התאריכים של hebcal.com.
final class AzkaraUITests: XCTestCase {
    private var app = XCUIApplication()
    private let friday = "2027-01-08T08:00:00Z"

    override func setUp() { continueAfterFailure = false }

    // MARK: עזרים

    private func person(_ n: Int, _ name: String, _ d: Int, _ m: Int, adar: Bool = false, year: Int = 0, minhag: String = "") -> String {
        "{\"id\":\"00000000-0000-0000-0000-00000000000\(n)\",\"name\":\"\(name)\",\"rel\":\"\",\"d\":\(d),\"m\":\(m),\"adarPlain\":\(adar),\"year\":\(year),\"minhag\":\"\(minhag)\"}"
    }

    private func launch(now: String? = nil, seed: [String] = [], reset: Bool = true, pending: Bool = false, extra: [String] = []) {
        app.terminate()
        var env = ["TZ": "Asia/Jerusalem", "UITEST_NOW": now ?? friday]
        if reset { env["UITEST_RESET"] = "1" }
        if !seed.isEmpty { env["UITEST_SEED"] = "[" + seed.joined(separator: ",") + "]" }
        if pending { env["UITEST_PENDING"] = "1" }
        app.launchEnvironment = env
        app.launchArguments = ["-seenGuide", "YES"] + extra
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    /// ‏SwiftUI עוטף ערכים משובצים בתווי כיווניות בלתי נראים; מתעלמים מהם בהשוואה
    private func loose(_ s: String) -> String {
        s.map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: "[\\u200e\\u200f\\u2066-\\u2069]*")
    }

    private func any(_ part: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@ OR value MATCHES %@", "(?s).*" + loose(part) + ".*", "(?s).*" + loose(part) + ".*")).firstMatch
    }

    /// מה שכן על המסך, בשורה אחת, כדי שהכשל יהיה קריא בלוג
    private func dump() -> String {
        var out: [String] = []
        func walk(_ s: XCUIElementSnapshot) {
            if !s.label.isEmpty { out.append(s.label) }
            if let v = s.value as? String, !v.isEmpty { out.append(v) }
            s.children.forEach(walk)
        }
        if let s = try? app.snapshot() { walk(s) }
        return String(out.joined(separator: " ¦ ").replacingOccurrences(of: "\n", with: " ").prefix(1800))
    }

    private func see(_ part: String, _ wait: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        if any(part).waitForExistence(timeout: wait) { return }
        shot("missing")
        print("TREE \(app.debugDescription)")
        XCTFail("not on screen: \(part) | have: \(dump())", file: file, line: line)
    }

    private func card(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
    }

    /// גרירה איטית מעל אזור המקלדת, כדי לא לדלג על שורות בטופס עצל
    private func scroll(down: Bool) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: down ? 0.45 : 0.3))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: down ? 0.2 : 0.55))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    /// גולל למטה, ואם האלמנט נשאר מעל המסך – בחזרה למעלה
    private func reach(_ e: XCUIElement) {
        for _ in 0..<6 where !(e.exists && e.isHittable) { app.swipeUp() }
        for _ in 0..<12 where !(e.exists && e.isHittable) { scroll(down: false) }
        for _ in 0..<12 where !(e.exists && e.isHittable) { scroll(down: true) }
    }

    private func press(_ e: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        if !e.waitForExistence(timeout: 10) { reach(e) }
        if !e.exists { print("TREE \(app.debugDescription)") }
        XCTAssertTrue(e.exists, "missing \(e)", file: file, line: line)
        if !e.isHittable { reach(e) }
        // פס הבדיקה הצהוב בתחתית מסתיר מ-XCUITest כפתורים נמוכים; אז לוחצים לפי מיקום
        if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
    }

    private func tap(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        press(app.buttons[label].firstMatch, file: file, line: line)
    }

    private func pick(_ title: String, _ value: String, file: StaticString = #filePath, line: UInt = #line) {
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        _ = picker.waitForExistence(timeout: 10)
        Thread.sleep(forTimeInterval: 1) // תפריט קודם עוד נסגר, ולחיצה מוקדמת הולכת לאיבוד
        // הכפתורים שמופיעים רק אחרי הפתיחה הם שורות התפריט
        let before = Set(app.buttons.allElementsBoundByIndex.map { $0.label })
        press(picker, file: file, line: line)
        let item = app.buttons[value].firstMatch
        if !item.waitForExistence(timeout: 3) {
            // בטקסט גדול התפריט מציג רק כמה שורות: גוררים משורה תחתונה לעליונה שלו
            for i in 0..<20 where !item.exists {
                let rows = app.buttons.allElementsBoundByIndex.filter { !before.contains($0.label) && $0.isHittable }
                    .sorted { $0.frame.minY < $1.frame.minY }
                print("MENU \(value): \(i) rows \(rows.map { $0.label })")
                if rows.count < 3 {
                    press(picker, file: file, line: line)
                    _ = item.waitForExistence(timeout: 3)
                    continue
                }
                let from = rows[rows.count - 2].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                let to = rows[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
            }
        }
        if !item.exists { print("TREE \(app.debugDescription)") }
        XCTAssertTrue(item.exists, "no option \(value) in \(title) | have: \(dump())", file: file, line: line)
        item.tap()
    }

    private func type(_ placeholder: String, _ text: String) {
        let field = app.textFields[placeholder]
        press(field)
        field.typeText(text)
    }

    private func flip(_ label: String) {
        let s = app.switches[label].firstMatch
        XCTAssertTrue(s.waitForExistence(timeout: 10), "no switch \(label)")
        for _ in 0..<5 where !s.isHittable { app.swipeUp() }
        let knob = s.switches.firstMatch
        if knob.exists { knob.tap() } else { s.tap() }
    }

    private func pending(_ count: Int, file: StaticString = #filePath, line: UInt = #line) -> String {
        let probe = app.staticTexts["pending"]
        XCTAssertTrue(probe.waitForExistence(timeout: 10), file: file, line: line)
        let ok = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label BEGINSWITH %@", "n=\(count)\n" ), object: probe)
        if count == 0 {
            let zero = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "n=0"), object: probe)
            XCTAssertEqual(XCTWaiter().wait(for: [zero], timeout: 10), .completed, "pending: \(probe.label)", file: file, line: line)
        } else {
            XCTAssertEqual(XCTWaiter().wait(for: [ok], timeout: 10), .completed, "pending: \(probe.label)", file: file, line: line)
        }
        print("PENDING \(probe.label.replacingOccurrences(of: "\n", with: " ; "))")
        return probe.label
    }

    private func allowNotifications() {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 8) { allow.tap() }
    }

    // MARK: מדריך

    func testGuideShowsOnceAndReopens() {
        app.launchEnvironment = ["UITEST_RESET": "1", "TZ": "Asia/Jerusalem"]
        app.launch()
        see("נר לכל יקיר")
        audit("0-guide")
        tap("המשך")
        see("שלא לפספס")
        tap("המשך")
        see("הכול אצלכם")
        tap("להתחיל")
        see("עוד אין שמות")
        app.terminate()
        app.launchEnvironment = ["TZ": "Asia/Jerusalem"]
        app.launch()
        see("עוד אין שמות")
        XCTAssertFalse(app.buttons["דלג"].exists, "guide shown again")
        tap("הדרכה")
        tap("דלג")
        see("עוד אין שמות")
    }

    // MARK: הוספה, צפייה, עריכה, מחיקה

    func testAddViewEditDeleteAndPersist() {
        launch()
        audit("1-empty")
        tap("להוסיף שם ראשון")
        type("שם הנפטר או הנפטרת", "משה בן יוסף")
        type("קרבה (לא חובה)", "אבא")
        XCTAssertTrue(app.buttons["לשמור"].isHittable, "save hidden with keyboard")
        XCTAssertTrue(app.buttons["ביטול"].isHittable)
        shot("2-keyboard")
        app.swipeUp()
        pick("יום", "י׳")
        pick("חודש", "טבת")
        tap("לשמור")
        see("י׳ בטבת · יום ראשון, 9.1.2028")
        see("בעוד 366 ימים")
        audit("3-timeline")

        press(card("משה בן יוסף"))
        see("אבא · נפטר/ה י׳ בטבת")
        see("יום השנה הקרוב · בעוד 366 ימים")
        see("י׳ בטבת תשפ״ח")
        see("מדליקים במוצאי שבת, 8.1.2028")
        see("השבת שלפני: 8.1.2028")
        see("י׳ בטבת תשפ״ט")
        see("28.12.2028")
        audit("4-person")
        tap("להדליק את הנר")
        see("תנצב״ה")

        tap("עריכה")
        let name = app.textFields["שם הנפטר או הנפטרת"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        XCTAssertEqual(name.value as? String, "משה בן יוסף", "edit form not filled")
        name.tap()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 30))
        name.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5)).tap()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 30))
        name.typeText("משה הלוי")
        app.swipeUp()
        pick("יום", "י״א")
        tap("לשמור")
        see("משה הלוי ז״ל")
        see("י״א בטבת תשפ״ח")

        launch(reset: false)
        see("משה הלוי")
        see("י״א בטבת · יום שני, 10.1.2028")

        press(card("משה הלוי"))
        tap("למחוק מהרשימה")
        tap("למחוק")
        see("עוד אין שמות")
        launch(reset: false)
        see("עוד אין שמות")
    }

    func testMoroccoFirstYearElevenMonths() {
        launch()
        tap("להוסיף שם")
        type("שם הנפטר או הנפטרת", "דוד")
        app.swipeUp()
        pick("מנהג", "מנהג מרוקו")
        pick("יום", "י׳")
        pick("חודש", "טבת")
        pick("שנה", "תשפ״ז")
        tap("לשמור")
        see("י׳ בטבת · יום ראשון, 9.1.2028")
        press(card("דוד"))
        see("אזכרת השנה (י״א חודש): י׳ בחשוון תשפ״ח – יום רביעי, 10.11.2027")
        see("זו השנה הראשונה")
        see("מה עושים – מנהג מרוקו")
    }

    func testGregorianDateAndSunset() {
        launch()
        tap("להוסיף שם")
        type("שם הנפטר או הנפטרת", "שרה")
        app.swipeUp()
        tap("לועזי")
        app.swipeUp()
        see("כ״ט בטבת תשפ״ז")
        flip("הפטירה הייתה אחרי השקיעה")
        see("א׳ בשבט תשפ״ז")
        shot("5-gregorian")
        tap("לשמור")
        see("א׳ בשבט")
        press(card("שרה"))
        see("נפטר/ה א׳ בשבט תשפ״ז")
    }

    func testFormValidation() {
        launch()
        tap("להוסיף שם")
        tap("לשמור")
        see("כתבו את שם הנפטר.")
        type("שם הנפטר או הנפטרת", "לאה")
        app.swipeUp()
        pick("חודש", "אדר (שנה רגילה)")
        pick("שנה", "תשפ״ז")
        tap("לשמור")
        app.swipeUp()
        see("שנת תשפ״ז הייתה מעוברת")
        pick("שנה", "לא ידועה")
        pick("יום", "ל׳")
        tap("לשמור")
        // באדר של שנה רגילה אין ל׳: אסור לשמור
        app.swipeUp()
        see("היו רק כ״ט ימים")
    }

    // MARK: סדר ותאריכים

    private var four: [String] {
        [person(1, "יוסף", 10, 10), person(2, "רחל", 15, 12, adar: true), person(3, "אברהם", 1, 11), person(4, "לאה", 15, 12, adar: true, minhag: "ash")]
    }

    func testTimelineOrderAdarRulesAndTomorrow() {
        launch(seed: four)
        see("א׳ בשבט · יום שבת, 9.1.2027")
        see("מחר · הערב מדליקים נר")
        see("ט״ו באדר א׳ · יום שני, 22.2.2027")
        see("ט״ו באדר ב׳ · יום רביעי, 24.3.2027")
        let y = ["אברהם", "לאה", "רחל", "יוסף"].map { card($0).frame.minY }
        XCTAssertEqual(y, y.sorted(), "wrong order \(y)")
        shot("6-timeline4")
    }

    func testAfterMidnightInIsraelIsToday() {
        // 00:30 ביום שבת בישראל (עדיין שישי ב-UTC)
        launch(now: "2027-01-08T22:30:00Z", seed: [person(3, "אברהם", 1, 11)])
        see("א׳ בשבט · יום שבת, 9.1.2027")
        see("היום")
        XCTAssertFalse(any("מחר").exists)
    }

    // MARK: תזכורות

    private func remindersFlow(extra: [String]) {
        launch(seed: [person(1, "יוסף", 10, 10)], pending: true, extra: extra)
        tap("תזכורות ואודות")
        flip("להזכיר לי")
        allowNotifications()
        see("שבוע לפני")
        audit("7-settings")
        tap("סגור")
        let all = pending(9)
        for line in ["2028-01-02 Sun 09:00|בעוד שבוע: יום השנה של יוסף",
                     "2028-01-08 Sat 09:00|הערב מדליקים נר נשמה",
                     "2028-01-09 Sun 09:00|היום יום השנה של יוסף",
                     "2028-12-28 Thu 09:00|היום יום השנה של יוסף",
                     "2029-12-16 Sun 09:00|היום יום השנה של יוסף"] {
            XCTAssertTrue(all.contains(line), "missing reminder \(line) in \(all.replacingOccurrences(of: "\n", with: " ; "))")
        }
    }

    func testRemindersScheduleChangeAndTurnOff() {
        remindersFlow(extra: [])
        tap("תזכורות ואודות")
        flip("שבוע לפני")
        flip("בערב שלפני")
        tap("סגור")
        _ = pending(3)
        launch(reset: false, pending: true)
        _ = pending(3)
        tap("תזכורות ואודות")
        see("ביום עצמו")
        flip("להזכיר לי")
        tap("סגור")
        _ = pending(0)
    }

    func testRemindersOnPhoneSetToHebrewCalendar() {
        remindersFlow(extra: ["-AppleLocale", "he_IL@calendar=hebrew"])
    }

    func testDeletingPersonCancelsReminders() {
        remindersFlow(extra: [])
        press(card("יוסף"))
        tap("למחוק מהרשימה")
        tap("למחוק")
        _ = pending(0)
    }

    // MARK: מודעה

    func testMemorialNotice() {
        launch(seed: [person(3, "אברהם", 1, 11)])
        press(card("אברהם"))
        tap("להכין מודעת אזכרה")
        see("אברהם ז״ל")
        see("במלאות שלושים לפטירת")
        type("איפה", "בית הכנסת")
        XCTAssertTrue(app.buttons["סגור"].isHittable)
        see("נתכנס")
        shot("8-notice")
        app.swipeUp()
        let share = app.buttons["לשתף את התמונה"].firstMatch
        for _ in 0..<5 where !share.isHittable { app.swipeUp() }
        if !share.isHittable { print("TREE \(app.debugDescription)") }
        XCTAssertTrue(share.isHittable, "share button unreachable | exists \(share.exists) frame \(share.exists ? share.frame : .zero) screen \(app.frame) keyboard \(app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .zero) | have: \(dump())")
    }
}
