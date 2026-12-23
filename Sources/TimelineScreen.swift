import SwiftUI

/// המסך הראשי: ציר השנה. כל יקיר הוא נר על הציר, לפי יום השנה הקרוב.
struct TimelineScreen: View {
    @EnvironmentObject private var store: Store
    @AppStorage("seenGuide") private var seenGuide = false
    @State private var path: [UUID] = []
    @State private var sheet: Sheet?

    enum Sheet: String, Identifiable { case add, settings, notice; var id: String { rawValue } }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                let list = store.upcoming()
                if list.isEmpty { empty } else { timeline(list) }
                footer
            }
            .background(Color.stone)
            .navigationTitle("אזכרה")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { seenGuide = false } label: { Image(systemName: "questionmark.circle") }.accessibilityLabel("הדרכה")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { sheet = .settings } label: { Image(systemName: store.reminders.on ? "bell.fill" : "bell") }.accessibilityLabel("תזכורות ואודות")
                    Button { sheet = .add } label: { Image(systemName: "plus") }.accessibilityLabel("להוסיף שם")
                }
            }
            .navigationDestination(for: UUID.self) { PersonScreen(id: $0) }
            .onAppear {
                // לצילום האוטומטי בסימולטור בלבד
                let shot = UserDefaults.standard.string(forKey: "shot")
                if shot == "person", let first = store.upcoming().first { path = [first.id] }
                if shot == "add" { sheet = .add }
                if shot == "notice" { sheet = .notice }
            }
        }
        .sheet(item: $sheet) { kind in
            Group {
                switch kind {
                case .add: EditSheet(person: nil)
                case .settings: SettingsSheet()
                case .notice: NoticeSheet(name: "אברהם בן שרה")
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }.environment(\.layoutDirection, .rightToLeft)
        }
    }

    private var empty: some View {
        VStack(spacing: 18) {
            Candle(lit: false, size: 110).padding(.top, 60)
            Text("עוד אין שמות").font(.system(.title, design: .serif).bold())
            Text("כתבו שם ותאריך פעם אחת,\nוהאפליקציה תזכור את יום השנה בכל שנה.")
                .multilineTextAlignment(.center).foregroundStyle(Color.faded)
            Button { sheet = .add } label: {
                Text("להוסיף שם ראשון").font(.headline).padding(.horizontal, 26).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
            .foregroundStyle(Color.stone)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    private func timeline(_ list: [Upcoming]) -> some View {
        let today = Hebrew.today()
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.element.id) { i, item in
                let h = item.next.hebrew
                let month = "\(Hebrew.monthName(h.m, h.y)) \(Hebrew.gematriya(h.y))"
                if i == 0 || month != "\(Hebrew.monthName(list[i - 1].next.hebrew.m, list[i - 1].next.hebrew.y)) \(Hebrew.gematriya(list[i - 1].next.hebrew.y))" {
                    HStack(spacing: 12) {
                        axis { Circle().fill(Color.slate).frame(width: 9, height: 9) }
                        Text(month).font(.system(.title3, design: .serif).bold()).foregroundStyle(Color.slate)
                        Spacer()
                    }
                    .frame(height: 46)
                }
                let days = Hebrew.days(from: today, to: item.next.date)
                HStack(spacing: 12) {
                    axis { Candle(lit: days <= 1, size: 34).background(Color.stone.opacity(days <= 1 ? 0 : 1)) }
                    Button { path = [item.id] } label: { card(item, days) }.buttonStyle(.plain)
                }
                .padding(.bottom, 10)
            }
        }
        .padding(.horizontal, 14)
    }

    private func axis<V: View>(@ViewBuilder _ node: () -> V) -> some View {
        ZStack {
            Rectangle().fill(Color.slate.opacity(0.28)).frame(width: 2)
            node()
        }
        .frame(width: 44)
    }

    private func card(_ item: Upcoming, _ days: Int) -> some View {
        let night = days <= 1
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(item.person.name) ז״ל").font(.system(.title3, design: .serif).bold())
                Spacer(minLength: 8)
                if !item.person.rel.isEmpty { Text(item.person.rel).font(.caption).opacity(0.7) }
            }
            Text("\(Hebrew.gematriya(item.next.hebrew.d)) ב\(Hebrew.monthName(item.next.hebrew.m, item.next.hebrew.y)) · \(Format.when(item.next.date))")
                .font(.subheadline).opacity(0.8)
            Text(days == 1 ? "מחר · הערב מדליקים נר" : Format.left(days))
                .font(.subheadline.bold())
                .foregroundStyle(night ? Color.flame : Color.slate)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(night ? Color.white : Color.ink)
        .background(night ? Color.night : Color.slab, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        Text("בחינם, בלי פרסומות ובלי הרשמה\nמיזם הכלים של גילעד רחמים")
            .font(.footnote).multilineTextAlignment(.center)
            .foregroundStyle(Color.faded)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
    }
}
