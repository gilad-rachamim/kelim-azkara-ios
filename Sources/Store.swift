import Foundation
import UserNotifications

struct Reminders: Codable, Equatable {
    var on = false
    var hour = 9
    var minute = 0
    var week = true
    var eve = true
    var day = true
}

struct Upcoming: Identifiable {
    let person: Person
    let next: Occurrence
    var id: UUID { person.id }
}

/// הרשימה נשמרת בטלפון בלבד
final class Store: ObservableObject {
    @Published var people: [Person] { didSet { save(); reschedule() } }
    @Published var reminders: Reminders { didSet { save(); reschedule() } }
    private let demo: Bool

    init() {
        let d = UserDefaults.standard
        demo = d.bool(forKey: "demo")
        people = (d.data(forKey: "people").flatMap { try? JSONDecoder().decode([Person].self, from: $0) }) ?? []
        reminders = (d.data(forKey: "reminders").flatMap { try? JSONDecoder().decode(Reminders.self, from: $0) }) ?? Reminders()
        if demo { people = Store.samples() }
    }

    private func save() {
        guard !demo else { return }
        let d = UserDefaults.standard
        d.set(try? JSONEncoder().encode(people), forKey: "people")
        d.set(try? JSONEncoder().encode(reminders), forKey: "reminders")
    }

    func upsert(_ p: Person) {
        if let i = people.firstIndex(where: { $0.id == p.id }) { people[i] = p } else { people.append(p) }
    }

    func upcoming() -> [Upcoming] {
        let today = Hebrew.today()
        return people.compactMap { p in Yahrzeit.upcoming(p, today: today, count: 1).first.map { Upcoming(person: p, next: $0) } }
            .sorted { $0.next.date < $1.next.date }
    }

    /// אפל מרשה עד 64 התראות ממתינות: מתזמנים את הקרובות, ומתחדשים בכל פתיחה
    func reschedule() {
        guard !demo else { return }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard reminders.on else { return }
        let today = Hebrew.today()
        var events: [(date: Date, title: String, body: String)] = []
        for p in people {
            if reminders.week, let e = Yahrzeit.elevenMonths(p) {
                events.append((Hebrew.addDays(e, -7), "בעוד שבוע: אזכרת השנה של \(p.name)", "\(Hebrew.label(Hebrew.hdate(e))), בתום י״א חודש."))
            }
            for o in Yahrzeit.upcoming(p, today: today, count: 3) {
                let lbl = Hebrew.label(o.hebrew)
                if reminders.week { events.append((Hebrew.addDays(o.date, -7), "בעוד שבוע: יום השנה של \(p.name)", "\(lbl), \(Format.when(o.date)). זמן לתאם מניין ועלייה לקבר.")) }
                if reminders.eve { events.append((Hebrew.addDays(o.date, -1), "הערב מדליקים נר נשמה", "מחר, \(lbl), יום השנה של \(p.name) ז״ל.")) }
                if reminders.day { events.append((o.date, "היום יום השנה של \(p.name)", "\(lbl). קדיש, לימוד לעילוי הנשמה ועלייה לקבר.")) }
            }
        }
        let now = Date()
        let requests: [(Date, UNNotificationRequest)] = events.enumerated().compactMap { i, ev in
            var c = Hebrew.gregorian.dateComponents([.year, .month, .day], from: ev.date)
            c.calendar = Calendar(identifier: .gregorian) // אחרת בטלפון שמוגדר ללוח עברי ההתראה לא מגיעה
            c.hour = reminders.hour
            c.minute = reminders.minute
            guard let fire = Calendar(identifier: .gregorian).date(from: c), fire > now else { return nil }
            let content = UNMutableNotificationContent()
            content.title = ev.title
            content.body = ev.body
            content.sound = .default
            return (fire, UNNotificationRequest(identifier: "ev\(i)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: false)))
        }
        for r in requests.sorted(by: { $0.0 < $1.0 }).prefix(60) { center.add(r.1) }
    }

    static func samples() -> [Person] {
        let today = Hebrew.hdate(Hebrew.today())
        func at(_ offset: Int, _ name: String, _ rel: String, _ mh: Minhag, _ years: Int) -> Person {
            let h = Hebrew.hdate(Hebrew.addDays(Hebrew.today(), offset))
            return Person(name: name, rel: rel, d: h.d, m: h.m, adarPlain: h.m == 12 && !Hebrew.isLeap(h.y), year: today.y - years, minhag: mh)
        }
        return [at(1, "אברהם בן שרה", "סבא", .morocco, 6), at(19, "רחל בת מרים", "סבתא", .general, 12),
                at(52, "יוסף בן דוד", "דוד", .ashkenaz, 3), at(140, "אסתר בת לאה", "", .general, 25)]
    }
}

enum Format {
    static let weekdays = ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שבת"]
    static func weekday(_ d: Date) -> Int { Hebrew.gregorian.component(.weekday, from: d) - 1 }
    static func dmy(_ d: Date) -> String {
        let c = Hebrew.gregorian.dateComponents([.year, .month, .day], from: d)
        return "\(c.day!).\(c.month!).\(c.year!)"
    }
    static func when(_ d: Date) -> String { "יום \(weekdays[weekday(d)]), \(dmy(d))" }
    static func left(_ n: Int) -> String {
        n == 0 ? "היום" : n == 1 ? "מחר" : n == 2 ? "בעוד יומיים" : "בעוד \(n) ימים"
    }
    static func candle(_ date: Date) -> String {
        let before = Hebrew.addDays(date, -1)
        switch weekday(date) {
        case 0: return "מדליקים במוצאי שבת, \(dmy(before))"
        case 6: return "מדליקים ביום שישי לפני הדלקת נרות שבת, \(dmy(before))"
        default: return "מדליקים בערב שלפני, \(when(before))"
        }
    }
    /// הנוסח כמו בכלי באתר. ליקט: גילעד רחמים.
    static func guide(_ minhag: Minhag, _ date: Date) -> [String] {
        let day = weekday(date)
        switch minhag {
        case .morocco:
            return [day == 6 || day == 0 ? "הסעודה והלימוד: ביום חמישי בערב (לא נהגו לעשות אזכרה במוצאי שבת)." : "הסעודה והלימוד: בערב שלפני יום האזכרה.",
                    day == 6 ? "עלייה לקבר: אפשר להקדים ליום שישי." : "עלייה לקבר: בבוקר יום האזכרה. גם בחודש ניסן ובחול המועד עולים.",
                    day == 6 ? "תענית להורים: כשיום האזכרה בשבת לא מתענים באותה שנה." : "תענית להורים: במרוקו ברוב המקומות הקפידו להתענות ביום הפטירה.",
                    "בשנה הראשונה עושים אזכרת השנה בתום י״א חודש, ושוב ביום הפטירה עצמו. כשאין מנהג במשפחה הולכים לפי יום הפטירה ולא לפי יום הקבורה.",
                    "נפטר באדר בשנה רגילה: בשנה מעוברת האזכרה באדר ב׳. נפטר בשנה מעוברת: בחודש שבו נפטר."]
        case .ashkenaz:
            return ["קדיש: בערבית, בשחרית ובמנחה של יום היארצייט.",
                    "בשבת שלפני: נוהגים לעלות לתורה, ורבים מפטירים. אומרים אל מלא רחמים.",
                    "נר נשמה: דולק מהערב שלפני ועד סוף היום.",
                    day == 6 ? "עלייה לקבר: לא בשבת; מקדימים או מאחרים לפי מנהג המשפחה." : "עלייה לקבר ולימוד משניות: ביום היארצייט.",
                    "נפטר באדר בשנה רגילה: בשנה מעוברת לפי הרמ״א באדר א׳, ויש מציינים גם באדר ב׳.",
                    "בשנה הראשונה, כשהקבורה התאחרה, יש נוהגים לפי יום הקבורה. שואלים את הרב."]
        case .general:
            return ["בערב שלפני: מדליקים נר נשמה, ובבית הכנסת אומרים קדיש בתפילת ערבית.",
                    "בשבת שלפני: רבים עולים לתורה, ובקהילות רבות אומרים \"השכבה\" או \"אל מלא רחמים\" לזכר הנפטר.",
                    "ביום עצמו: אומרים קדיש בשלוש התפילות, ויש שעוברים לפני התיבה.",
                    "עלייה לקבר: אומרים פרקי תהילים, ורבים קוראים מפרק קי״ט את הפסוקים שמתחילים באותיות שמו של הנפטר ואחריהם את אותיות המילה \"נשמה\".",
                    "לימוד וסעודה: לומדים משניות לעילוי הנשמה, אומרים דברי תורה ודברים לזכרו, ויש שעורכים סעודה.",
                    "צדקה: נוהגים לתת צדקה לזכר הנפטר."]
        }
    }
}
