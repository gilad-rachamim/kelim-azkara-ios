import Foundation

// לוח עברי וכללי יום השנה. מספור החודשים כמו בכלי באתר (hebcal):
// ניסן=1 … אלול=6, תשרי=7 … שבט=11, אדר / אדר א׳=12, אדר ב׳=13.
// הבדיקה tests/main.swift משווה את הקובץ הזה לתוצאות של הכלי באתר.

enum Hebrew {
    static let gregorian: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    static func isLeap(_ y: Int) -> Bool { (7 * y + 1) % 19 < 7 }
    static func monthsInYear(_ y: Int) -> Int { isLeap(y) ? 13 : 12 }

    // חשבון המולד והדחיות (כמו ב-HebDate של אפליקציית שמחות). לא משתמשים בלוח העברי של Foundation: הוא טועה בשנים 5806–5807.

    /// מספר החודש בסדר השנה (תשרי=1, אדר א׳=6, אדר / אדר ב׳=7, ניסן=8)
    private static func position(_ m: Int, _ y: Int) -> Int {
        if m >= 7 && m <= 11 { return m - 6 }
        if m <= 6 { return m + 7 }
        if m == 12 { return isLeap(y) ? 6 : 7 }
        return 7
    }

    private static func elapsed(_ year: Int) -> Int {
        let months = (235 * year - 234) / 19
        let day = 29 * months + (12084 + 13753 * months) / 25920
        return (3 * (day + 1)) % 7 < 3 ? day + 1 : day
    }

    private static func newYear(_ year: Int) -> Int {
        let before = elapsed(year - 1), this = elapsed(year), after = elapsed(year + 1)
        return this + (after - this == 356 ? 2 : this - before == 382 ? 1 : 0)
    }

    private static func length(at position: Int, _ year: Int) -> Int {
        let days = newYear(year + 1) - newYear(year)
        switch position {
        case 2: return days % 10 == 5 ? 30 : 29
        case 3: return days % 10 == 3 ? 29 : 30
        case 6: return isLeap(year) ? 30 : 0
        case 1, 5, 8, 10, 12: return 30
        default: return 29
        }
    }

    /// א׳ בתשרי תשפ״ז = 12.9.2026
    private static let anchor = gregorian.date(from: DateComponents(year: 2026, month: 9, day: 12, hour: 12))!
    private static let anchorDay = newYear(5787)

    private static func firstOfMonth(_ m: Int, _ y: Int) -> Date {
        let before = (1..<position(m, y)).reduce(0) { $0 + length(at: $1, y) }
        return addDays(anchor, newYear(y) - anchorDay + before)
    }

    static func daysInMonth(_ m: Int, _ y: Int) -> Int { length(at: position(m, y), y) }
    static func longCheshvan(_ y: Int) -> Bool { daysInMonth(8, y) == 30 }
    static func shortKislev(_ y: Int) -> Bool { daysInMonth(9, y) == 29 }

    /// תאריך לועזי (צהרי היום ב-UTC). יום שגולש מעבר לסוף החודש ממשיך לחודש הבא.
    static func date(_ h: HDate) -> Date {
        gregorian.date(byAdding: .day, value: h.d - 1, to: firstOfMonth(h.m, h.y))!
    }

    static func hdate(_ date: Date) -> HDate {
        let number = anchorDay + Int((date.timeIntervalSince(anchor) / 86400).rounded())
        var y = 5787 + Int(Double(number - anchorDay) / 365.2468) + 1
        while newYear(y) > number { y -= 1 }
        var rest = number - newYear(y)
        var f = 1
        while rest >= length(at: f, y) {
            rest -= length(at: f, y)
            f += 1
        }
        let m: Int
        if f <= 5 { m = f + 6 }
        else if f == 6 { m = 12 }
        else if f == 7 { m = isLeap(y) ? 13 : 12 }
        else { m = f - 7 }
        return HDate(d: rest + 1, m: m, y: y)
    }

    /// היום לפי השעון של הטלפון, כצהריים ב-UTC (כדי שהחישוב לא יזוז עם אזור הזמן)
    static func today(_ now: Date = Hebrew.now) -> Date { utcNoon(of: now) }

    /// "עכשיו". בבדיקות אפשר לקבע אותו עם UITEST_NOW
    static var now: Date {
        #if DEBUG
        if let s = ProcessInfo.processInfo.environment["UITEST_NOW"], let d = ISO8601DateFormatter().date(from: s) { return d }
        #endif
        return Date()
    }

    static func utcNoon(of date: Date, in zone: TimeZone = .current) -> Date {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = zone
        var c = local.dateComponents([.year, .month, .day], from: date)
        c.hour = 12
        return gregorian.date(from: c)!
    }

    static func addDays(_ d: Date, _ n: Int) -> Date { gregorian.date(byAdding: .day, value: n, to: d)! }
    static func days(from a: Date, to b: Date) -> Int { Int((b.timeIntervalSince(a) / 86400).rounded()) }

    static func gematriya(_ number: Int) -> String {
        var n = number % 1000
        if n == 0 { n = number }
        var out = ""
        for (v, l) in [(400, "ת"), (300, "ש"), (200, "ר"), (100, "ק")] {
            while n >= v { out += l; n -= v }
        }
        if n == 15 { out += "טו"; n = 0 }
        if n == 16 { out += "טז"; n = 0 }
        for (v, l) in [(90, "צ"), (80, "פ"), (70, "ע"), (60, "ס"), (50, "נ"), (40, "מ"), (30, "ל"), (20, "כ"), (10, "י"),
                       (9, "ט"), (8, "ח"), (7, "ז"), (6, "ו"), (5, "ה"), (4, "ד"), (3, "ג"), (2, "ב"), (1, "א")] where n >= v {
            out += l; n -= v
        }
        if out.count == 1 { return out + "׳" }
        if out.count > 1 { out.insert("״", at: out.index(before: out.endIndex)) }
        return out
    }

    static func monthName(_ m: Int, _ y: Int) -> String {
        if m == 12 { return isLeap(y) ? "אדר א׳" : "אדר" }
        return ["", "ניסן", "אייר", "סיוון", "תמוז", "אב", "אלול", "תשרי", "חשוון", "כסלו", "טבת", "שבט", "אדר", "אדר ב׳"][m]
    }

    static func label(_ h: HDate) -> String { "\(gematriya(h.d)) ב\(monthName(h.m, h.y)) \(gematriya(h.y))" }
}

struct HDate: Equatable, Codable {
    var d: Int
    var m: Int
    var y: Int
}

enum Minhag: String, Codable, CaseIterable {
    case general = "", morocco = "ma", ashkenaz = "ash"
    var title: String {
        switch self {
        case .general: return "כללי"
        case .morocco: return "מנהג מרוקו"
        case .ashkenaz: return "מנהג אשכנז"
        }
    }
}

struct Person: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var rel: String = ""
    var d: Int
    var m: Int
    /// אדר של שנה רגילה
    var adarPlain: Bool = false
    /// שנת הפטירה, 0 אם לא ידועה
    var year: Int = 0
    var minhag: Minhag = .general

    var deathLabel: String {
        "\(Hebrew.gematriya(d)) ב\(adarPlain ? "אדר" : (m == 12 ? "אדר א׳" : Hebrew.monthName(m, 5784)))" + (year > 0 ? " \(Hebrew.gematriya(year))" : "")
    }
}

struct Occurrence {
    let hebrew: HDate
    let date: Date
    let note: String
}

enum Yahrzeit {
    /// כללי יום השנה כשידועה שנת הפטירה (אותם כללים כמו getYahrzeit של hebcal)
    static func byYear(_ death: HDate, target t: Int) -> HDate? {
        guard t > death.y else { return nil }
        var n = death
        if n.m == 8 && n.d == 30 && !Hebrew.longCheshvan(n.y + 1) {
            n = Hebrew.hdate(Hebrew.addDays(Hebrew.date(HDate(d: 1, m: 9, y: t)), -1))
        } else if n.m == 9 && n.d == 30 && Hebrew.shortKislev(n.y + 1) {
            n = Hebrew.hdate(Hebrew.addDays(Hebrew.date(HDate(d: 1, m: 10, y: t)), -1))
        } else if n.m == 13 {
            n.m = Hebrew.monthsInYear(t)
        } else if n.m == 12 && n.d == 30 && !Hebrew.isLeap(t) {
            n.d = 30; n.m = 11
        }
        if n.m == 8 && n.d == 30 && !Hebrew.longCheshvan(t) {
            n.m = 9; n.d = 1
        } else if n.m == 9 && n.d == 30 && Hebrew.shortKislev(t) {
            n.m = 10; n.d = 1
        }
        n.y = t
        return n
    }

    static func occurrence(_ r: Person, year hy: Int) -> Occurrence? {
        var notes: [String] = []
        var h: HDate
        if r.year > 0 {
            guard let found = byYear(HDate(d: r.d, m: r.m, y: r.year), target: hy) else { return nil }
            h = found
            if h.d != r.d { notes.append("התאריך זז השנה לפי כללי הלוח") }
        } else {
            var m = r.m
            let leap = Hebrew.isLeap(hy)
            if m == 12 || m == 13 { m = leap ? (r.adarPlain ? (r.minhag == .ashkenaz ? 12 : 13) : r.m) : 12 }
            var d = r.d
            let dim = Hebrew.daysInMonth(m, hy)
            if d > dim { d = dim; notes.append("השנה אין ל׳ בחודש הזה") }
            h = HDate(d: d, m: m, y: hy)
        }
        if r.adarPlain && r.minhag != .general && Hebrew.isLeap(hy) {
            h = HDate(d: r.d, m: r.minhag == .ashkenaz ? 12 : 13, y: hy)
        }
        if (r.m == 12 || r.m == 13) && r.minhag == .general && (Hebrew.isLeap(hy) || !r.adarPlain) {
            notes.append("באדר המנהגים חלוקים בשנה מעוברת")
        }
        if r.year > 0 && hy == r.year + 1 { notes.append("זו השנה הראשונה, ויש בה מנהגים מיוחדים") }
        let date = Hebrew.date(h)
        return Occurrence(hebrew: Hebrew.hdate(date), date: date,
                          note: notes.isEmpty ? "" : notes.joined(separator: "; ") + " – שואלים את הרב")
    }

    static func upcoming(_ r: Person, today: Date, count: Int = 5) -> [Occurrence] {
        var out: [Occurrence] = []
        var hy = Hebrew.hdate(today).y
        let last = hy + count + 2
        while out.count < count && hy < last {
            if let o = occurrence(r, year: hy), o.date >= today { out.append(o) }
            hy += 1
        }
        return out
    }

    /// אזכרת השנה של מנהג מרוקו: בתום י״א חודש
    static func elevenMonths(_ r: Person) -> Date? {
        guard r.minhag == .morocco, r.year > 0 else { return nil }
        var date = Hebrew.date(HDate(d: r.d, m: r.m, y: r.year))
        for _ in 0..<11 {
            let h = Hebrew.hdate(date)
            date = Hebrew.addDays(date, Hebrew.daysInMonth(h.m, h.y))
        }
        return date
    }
}
