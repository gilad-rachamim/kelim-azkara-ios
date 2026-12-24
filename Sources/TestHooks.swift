import SwiftUI
import UserNotifications

/// ווים לבדיקות בלבד. בגרסה שמופצת אין להם שום פעולה.
enum TestHooks {
    static func reset() {
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        guard env["UITEST_RESET"] != nil, let id = Bundle.main.bundleIdentifier else { return }
        UserDefaults.standard.removePersistentDomain(forName: id)
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        if let seed = env["UITEST_SEED"] { UserDefaults.standard.set(Data(seed.utf8), forKey: "people") }
        #endif
    }

    static func now(_ real: Date) -> Date {
        #if DEBUG
        if let s = ProcessInfo.processInfo.environment["UITEST_NOW"], let d = ISO8601DateFormatter().date(from: s) { return d }
        #endif
        return real
    }
}

extension View {
    /// בבדיקות: מציג את ההתראות שממתינות במערכת
    @ViewBuilder func pendingProbe() -> some View {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_PENDING"] != nil {
            overlay(alignment: .bottom) { PendingProbe() }
        } else {
            self
        }
        #else
        self
        #endif
    }
}

#if DEBUG
private struct PendingProbe: View {
    @State private var text = "…"

    var body: some View {
        Text(text).font(.system(size: 8)).frame(maxWidth: .infinity, maxHeight: 40).clipped()
            .background(Color.yellow).foregroundStyle(.black)
            .allowsHitTesting(false)
            .accessibilityIdentifier("pending")
            .task {
                while !Task.isCancelled {
                    text = await Self.read()
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                }
            }
    }

    private static func read() async -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Jerusalem")
        f.dateFormat = "yyyy-MM-dd EEE HH:mm"
        let lines = await UNUserNotificationCenter.current().pendingNotificationRequests().map { r -> String in
            let fire = (r.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
                ?? (r.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()
            return "\(fire.map { f.string(from: $0) } ?? "never")|\(r.content.title)"
        }.sorted()
        return (["n=\(lines.count)"] + lines).joined(separator: "\n")
    }
}
#endif
