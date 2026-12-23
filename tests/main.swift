import Foundation

// משווה את Sources/Logic.swift לתוצאות של הכלי באתר (tests/reference.json)
struct Case: Decodable { let d: Int; let m: Int; let y: Int; let ap: Bool; let mh: String; let hy: Int; let date: String; let eleven: String }
enum Value: Decodable {
    case s(String), i(Int)
    init(from d: Decoder) throws {
        let c = try d.singleValueContainer()
        if let i = try? c.decode(Int.self) { self = .i(i) } else { self = .s(try c.decode(String.self)) }
    }
    var int: Int { if case .i(let v) = self { return v }; return 0 }
    var str: String { if case .s(let v) = self { return v }; return "" }
}
struct Ref: Decodable { let convert: [[Value]]; let yahrzeit: [Case] }

let f = DateFormatter()
f.calendar = Hebrew.gregorian; f.timeZone = TimeZone(identifier: "UTC"); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
func noon(_ s: String) -> Date { f.date(from: s)!.addingTimeInterval(12 * 3600) }

let ref = try JSONDecoder().decode(Ref.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
var bad = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String) {
    if ok { return }
    bad += 1
    if bad <= 25 { print(what()) }
}
for row in ref.convert {
    let h = Hebrew.hdate(noon(row[0].str))
    check(h == HDate(d: row[1].int, m: row[2].int, y: row[3].int), "convert \(row[0].str) -> \(h)")
    check(f.string(from: Hebrew.date(h)) == row[0].str, "back \(row[0].str)")
}
for c in ref.yahrzeit {
    let p = Person(name: "x", d: c.d, m: c.m, adarPlain: c.ap, year: c.y, minhag: Minhag(rawValue: c.mh)!)
    let got = Yahrzeit.occurrence(p, year: c.hy).map { f.string(from: $0.date) } ?? ""
    check(got == c.date, "yahrzeit \(c.d)/\(c.m)/\(c.y) ap=\(c.ap) mh=\(c.mh) hy=\(c.hy): \(got) != \(c.date)")
    if !c.eleven.isEmpty {
        let e = Yahrzeit.elevenMonths(p).map { f.string(from: $0) } ?? ""
        check(e == c.eleven, "eleven \(c.d)/\(c.m)/\(c.y): \(e) != \(c.eleven)")
    }
}
print("convert \(ref.convert.count), yahrzeit \(ref.yahrzeit.count), mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
