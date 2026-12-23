import SwiftUI

struct PersonScreen: View {
    let id: UUID
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var lit = false
    @State private var sheet: Sheet?
    @State private var confirmDelete = false

    enum Sheet: String, Identifiable { case edit, notice; var id: String { rawValue } }

    var body: some View {
        if let p = store.people.first(where: { $0.id == id }) {
            content(p)
        }
    }

    private func content(_ p: Person) -> some View {
        let today = Hebrew.today()
        let list = Yahrzeit.upcoming(p, today: today)
        return ScrollView {
            VStack(spacing: 16) {
                hero(p, list.first, today)
                if let o = list.first { details(p, o, today) }
                if list.count > 1 {
                    block("השנים הבאות") {
                        ForEach(list.dropFirst(), id: \.date) { o in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Hebrew.label(o.hebrew)).font(.headline)
                                Text(Format.when(o.date)).font(.subheadline).foregroundStyle(Color.faded)
                            }
                        }
                    }
                }
                if let o = list.first {
                    ShareLink(item: share(p, o)) {
                        Label("להזכיר למשפחה", systemImage: "paperplane").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent).foregroundStyle(Color.stone)
                }
                Button { sheet = .notice } label: {
                    Label("להכין מודעת אזכרה", systemImage: "doc.richtext").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
                Button("למחוק מהרשימה", role: .destructive) { confirmDelete = true }.padding(.top, 8)
            }
            .padding(16)
        }
        .background(Color.stone)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("עריכה") { sheet = .edit } }
        .confirmationDialog("למחוק את \(p.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("למחוק", role: .destructive) {
                dismiss()
                store.people.removeAll { $0.id == p.id }
            }
        }
        .sheet(item: $sheet) { kind in
            Group {
                switch kind {
                case .edit: EditSheet(person: p)
                case .notice: NoticeSheet(name: p.name)
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: lit)
        .onAppear { if let o = list.first, Hebrew.days(from: today, to: o.date) <= 1 { lit = true } }
    }

    private func hero(_ p: Person, _ o: Occurrence?, _ today: Date) -> some View {
        VStack(spacing: 10) {
            Button { lit.toggle() } label: { Candle(lit: lit, size: 120) }
                .accessibilityLabel(lit ? "הנר דולק" : "להדליק את הנר")
            Text("\(p.name) ז״ל").font(.system(.largeTitle, design: .serif).bold()).multilineTextAlignment(.center)
            Text([p.rel, "נפטר/ה \(p.deathLabel)"].filter { !$0.isEmpty }.joined(separator: " · ")).font(.subheadline).opacity(0.75)
            Text(lit ? "תנצב״ה" : "נגיעה בנר מדליקה אותו").font(.footnote).opacity(0.6)
        }
        .foregroundStyle(.white)
        .padding(.vertical, 26).padding(.horizontal, 14)
        .frame(maxWidth: .infinity)
        .background(Color.night, in: RoundedRectangle(cornerRadius: 24))
    }

    private func details(_ p: Person, _ o: Occurrence, _ today: Date) -> some View {
        VStack(spacing: 16) {
            block("יום השנה הקרוב · \(Format.left(Hebrew.days(from: today, to: o.date)))") {
                Text(Hebrew.label(o.hebrew)).font(.system(.title2, design: .serif).bold())
                Text(Format.when(o.date)).font(.title3)
                Label(Format.candle(o.date), systemImage: "flame")
                Label("השבת שלפני: \(Format.dmy(Hebrew.addDays(o.date, -(Format.weekday(o.date) == 6 ? 7 : Format.weekday(o.date) + 1))))", systemImage: "book")
                if let e = Yahrzeit.elevenMonths(p), e >= today {
                    Label("אזכרת השנה (י״א חודש): \(Hebrew.label(Hebrew.hdate(e))) – \(Format.when(e))", systemImage: "calendar")
                }
                if !o.note.isEmpty { Text(o.note).font(.footnote).foregroundStyle(.orange) }
            }
            block("מה עושים – \(p.minhag.title)") {
                ForEach(Format.guide(p.minhag, o.date), id: \.self) { Text($0) }
                Text("ליקט: גילעד רחמים. בשאלה למעשה שואלים את הרב.").font(.footnote).foregroundStyle(Color.faded)
            }
        }
    }

    private func block<V: View>(_ title: String, @ViewBuilder _ body: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.caption.bold()).foregroundStyle(Color.slate)
            body()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color.ink)
        .background(Color.slab, in: RoundedRectangle(cornerRadius: 16))
    }

    private func share(_ p: Person, _ o: Occurrence) -> String {
        "תזכורת למשפחה: ב\(Format.when(o.date)) (\(Hebrew.label(o.hebrew))) יחול יום השנה של \(p.name) ז״ל.\n" +
        "היום העברי מתחיל בערב שלפני, ואז מדליקים נר נשמה."
    }
}
