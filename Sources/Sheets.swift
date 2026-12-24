import SwiftUI
import UserNotifications

/// הוספה ועריכה של שם
struct EditSheet: View {
    let person: Person?
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var rel = ""
    @State private var minhag = Minhag.general
    @State private var hebrewMode = true
    @State private var day = 1
    @State private var month = "7"
    @State private var year = 0
    @State private var greg = Hebrew.now
    @State private var afterSunset = false
    @State private var error = ""

    private let months: [(String, String)] = [("7", "תשרי"), ("8", "חשוון"), ("9", "כסלו"), ("10", "טבת"), ("11", "שבט"), ("A", "אדר (שנה רגילה)"),
                                             ("12", "אדר א׳"), ("13", "אדר ב׳"), ("1", "ניסן"), ("2", "אייר"), ("3", "סיוון"), ("4", "תמוז"), ("5", "אב"), ("6", "אלול")]
    private var thisYear: Int { Hebrew.hdate(Hebrew.today()).y }
    private var converted: HDate {
        let d = Hebrew.utcNoon(of: greg)
        return Hebrew.hdate(afterSunset ? Hebrew.addDays(d, 1) : d)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("שם הנפטר או הנפטרת", text: $name)
                    TextField("קרבה (לא חובה)", text: $rel)
                    Picker("מנהג", selection: $minhag) { ForEach(Minhag.allCases, id: \.self) { Text($0.title) } }
                }
                Section("תאריך הפטירה") {
                    Picker("תאריך", selection: $hebrewMode) {
                        Text("עברי").tag(true)
                        Text("לועזי").tag(false)
                    }
                    .pickerStyle(.segmented)
                    if hebrewMode {
                        Picker("יום", selection: $day) { ForEach(1...30, id: \.self) { Text(Hebrew.gematriya($0)).tag($0) } }
                        Picker("חודש", selection: $month) { ForEach(months, id: \.0) { Text($0.1).tag($0.0) } }
                        Picker("שנה", selection: $year) {
                            Text("לא ידועה").tag(0)
                            ForEach((thisYear - 150...thisYear).reversed(), id: \.self) { Text(Hebrew.gematriya($0)).tag($0) }
                        }
                    } else {
                        DatePicker("תאריך לועזי", selection: $greg, in: ...Hebrew.now, displayedComponents: .date)
                        Toggle("הפטירה הייתה אחרי השקיעה", isOn: $afterSunset)
                        LabeledContent("בעברי", value: Hebrew.label(converted))
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            // ההודעה נשארת מעל הטופס: בטקסט גדול או עם מקלדת, שורה בתחתית הטופס לא נראית
            .safeAreaInset(edge: .top) {
                if !error.isEmpty {
                    Text(error).foregroundStyle(.red).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(10).frame(maxWidth: .infinity).background(.bar)
                }
            }
            .navigationTitle(person == nil ? "שם חדש" : "עריכה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("ביטול") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("לשמור", action: save) }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let p = person else { return }
        name = p.name; rel = p.rel; minhag = p.minhag; day = p.d; year = p.year
        month = p.adarPlain ? "A" : String(p.m)
    }

    private func save() {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { error = "כתבו את שם הנפטר."; return }
        var d = day, m = month == "A" ? 12 : Int(month)!, y = year, adarPlain = month == "A"
        if !hebrewMode {
            let h = converted
            d = h.d; m = h.m; y = h.y
            adarPlain = h.m == 12 && !Hebrew.isLeap(h.y)
        } else if y > 0 {
            let leap = Hebrew.isLeap(y), g = Hebrew.gematriya(y)
            if month == "A" && leap { error = "שנת \(g) הייתה מעוברת. בחרו אדר א׳ או אדר ב׳."; return }
            if (m == 13 || month == "12") && !leap { error = "בשנת \(g) היה רק אדר אחד. בחרו \"אדר (שנה רגילה)\"."; return }
            if d > Hebrew.daysInMonth(m, y) { error = "בחודש הזה בשנת \(g) היו רק כ״ט ימים."; return }
        } else if month == "A" && d == 30 {
            error = "באדר של שנה רגילה היו רק כ״ט ימים."; return
        }
        var rec = Person(name: clean, rel: rel.trimmingCharacters(in: .whitespaces), d: d, m: m, adarPlain: adarPlain, year: y, minhag: minhag)
        if let p = person { rec.id = p.id }
        store.upsert(rec)
        dismiss()
    }
}

struct SettingsSheet: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var denied = false

    var body: some View {
        NavigationStack {
            Form {
                Section("תזכורות לפי התאריך העברי") {
                    Toggle("להזכיר לי", isOn: Binding(get: { store.reminders.on }, set: setOn))
                    if store.reminders.on {
                        DatePicker("בשעה", selection: time, displayedComponents: .hourAndMinute)
                        Toggle("שבוע לפני", isOn: $store.reminders.week)
                        Toggle("בערב שלפני", isOn: $store.reminders.eve)
                        Toggle("ביום עצמו", isOn: $store.reminders.day)
                    }
                    if denied { Text("ההתראות חסומות. אפשר לאשר אותן בהגדרות הטלפון.").foregroundStyle(.orange) }
                }
                Section("אודות") {
                    Text("התאריכים מחושבים בטלפון לפי הלוח העברי. באדר של שנה מעוברת, כשאין השנה ל׳ בחודש, בשנה הראשונה ובכל שאלה של מנהג – שואלים את הרב. הרשימה נשמרת רק במכשיר הזה.")
                    Text("מיזם חסד, בלי כוונת רווח. מיזם הכלים של גילעד רחמים.")
                    Link("לכל הכלים בחינם", destination: URL(string: "https://hakelim.com/kelim/")!)
                }
            }
            .navigationTitle("תזכורות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } } }
        }
    }

    private var time: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: store.reminders.hour, minute: store.reminders.minute, second: 0, of: Date()) ?? Date() },
                set: { d in
                    var r = store.reminders
                    r.hour = Calendar.current.component(.hour, from: d)
                    r.minute = Calendar.current.component(.minute, from: d)
                    store.reminders = r
                })
    }

    private func setOn(_ on: Bool) {
        guard on else { store.reminders.on = false; return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async { store.reminders.on = ok; denied = !ok }
        }
    }
}

/// מודעת אזכרה: תמונה שקטה לשיתוף, נוצרת בטלפון
struct NoticeSheet: View {
    let name: String
    @Environment(\.dismiss) private var dismiss
    @State private var kind = 0
    @State private var who = ""
    @State private var when = ""
    @State private var place = ""
    @State private var family = ""
    @State private var image: Image?

    private let kinds = [("אזכרה", "במלאות שלושים לפטירת", "שלושים"), ("אזכרה", "במלאות שנה לפטירת", "שנה"), ("אזכרה", "ביום השנה לפטירת", "יום השנה"),
                         ("הקמת מצבה", "על קבר", "מצבה"), ("ימי השבעה", "המשפחה יושבת שבעה על פטירת", "שבעה")]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    poster.scaleEffect(0.9).frame(maxWidth: .infinity).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                }
                Section {
                    Picker("סוג", selection: $kind) { ForEach(kinds.indices, id: \.self) { Text(kinds[$0].2) } }.pickerStyle(.segmented)
                    TextField("שם", text: $who)
                    TextField(kind == 4 ? "עד מתי" : "מתי (יום שלישי, ט״ו בכסלו, בשעה 16:00)", text: $when)
                    TextField(kind == 4 ? "כתובת בית האבל" : "איפה", text: $place)
                    TextField("חתימת המשפחה", text: $family)
                }
            }
            .scrollDismissesKeyboard(.immediately)
            // כפתור השיתוף תמיד על המסך: בטקסט גדול הוא היה שלושה מסכים למטה, מתחת למקלדת
            .safeAreaInset(edge: .bottom) {
                if let image {
                    ShareLink(item: image, preview: SharePreview("מודעת אזכרה", image: image)) {
                        Label("לשתף את התמונה", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal).padding(.vertical, 8).background(.bar)
                }
            }
            .navigationTitle("מודעה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } } }
            .onAppear { who = name; render() }
            .onChange(of: [String(kind), who, when, place, family]) { render() }
        }
    }

    private var poster: some View {
        let k = kinds[kind]
        return VStack(spacing: 10) {
            Text(k.0).font(.system(size: 36, weight: .bold, design: .serif))
            Text(k.1).font(.system(size: 17))
            Text((who.isEmpty ? "שם הנפטר/ת" : who) + " ז״ל").font(.system(size: 30, weight: .bold, design: .serif))
            Rectangle().frame(width: 60, height: 1.5).padding(.vertical, 6)
            if kind != 4 && !(when.isEmpty && place.isEmpty) { Text("נתכנס").font(.system(size: 16)) }
            if !when.isEmpty { Text(when).font(.system(size: 18, weight: .bold)) }
            if !place.isEmpty { Text(place).font(.system(size: 18)) }
            if !family.isEmpty { Text(family).font(.system(size: 21, weight: .bold, design: .serif)).padding(.top, 8) }
            Text("תנצב״ה").font(.system(size: 17, design: .serif)).padding(.top, 8)
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Color(red: 0.16, green: 0.17, blue: 0.20))
        .padding(28)
        .frame(width: 320)
        .frame(minHeight: 400)
        .background(Color(red: 0.93, green: 0.92, blue: 0.89))
        .overlay(Rectangle().stroke(Color(red: 0.45, green: 0.45, blue: 0.47), lineWidth: 1.5).padding(12))
        .environment(\.layoutDirection, .rightToLeft)
    }

    @MainActor private func render() {
        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3
        image = renderer.uiImage.map { Image(uiImage: $0) }
    }
}

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0

    private let pages = [
        ("נר לכל יקיר", "כותבים שם ותאריך פטירה, עברי או לועזי, ורואים על ציר השנה מתי חל יום השנה."),
        ("שלא לפספס", "תזכורת שבוע לפני, בערב שלפני וביום עצמו. נבקש אישור להתראות רק כשתפעילו אותן."),
        ("הכול אצלכם", "הרשימה נשמרת רק בטלפון. בחינם, בלי פרסומות ובלי הרשמה. בשאלה של מנהג שואלים את הרב.")
    ]

    var body: some View {
        ZStack {
            Color.night.ignoresSafeArea()
            VStack {
                HStack {
                    Button("דלג", action: done)
                    Spacer()
                }
                .padding()
                Spacer()
                Candle(lit: true, size: CGFloat(110 + page * 14))
                Text(pages[page].0).font(.system(.largeTitle, design: .serif).bold()).padding(.top, 24)
                Text(pages[page].1).font(.title3).multilineTextAlignment(.center).padding(.horizontal, 32).opacity(0.85)
                Spacer()
                Button {
                    if page < pages.count - 1 { withAnimation { page += 1 } } else { done() }
                } label: {
                    Text(page < pages.count - 1 ? "המשך" : "להתחיל").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent).tint(.flame).foregroundStyle(Color.night)
                .padding(24)
            }
            .foregroundStyle(.white)
        }
    }
}
