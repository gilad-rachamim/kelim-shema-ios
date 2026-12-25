import Foundation

struct Block: Decodable, Identifiable {
    let k: String          // t = said aloud, w = whispered, r = instruction from the siddur
    let t: String
    let src: Int
    let times: Int?
    let night: Int?        // Ana BeKoach line: 1 = Saturday night ... 7 = Friday night
    let label: String?
    let letters: String?
    var id: Int { src }
}

struct Portion: Decodable, Identifiable {
    let title: String
    let blocks: [Block]
    let folded: Bool?
    var id: String { title }
}

struct Siddur: Decodable {
    let ref: String
    let version: String
    let license: String
    let sections: [Portion]
}

enum Nusach: String, CaseIterable, Identifiable {
    case ashkenaz, sefard, edot
    var id: String { rawValue }
    // built by concatenation: interpolating would wrap the name in invisible bidi marks
    var title: String { "נוסח " + name }
    var name: String {
        switch self {
        case .ashkenaz: return "אשכנז"
        case .sefard: return "ספרד"
        case .edot: return "עדות המזרח"
        }
    }
}

enum Library {
    static let all: [String: Siddur] = {
        guard let url = Bundle.main.url(forResource: "texts", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: Siddur].self, from: data)
        else { fatalError("texts.json is missing or damaged") }
        return decoded
    }()

    static func siddur(_ n: Nusach) -> Siddur { all[n.rawValue]! }
}

enum Night {
    /// Which night is it: 1 = Saturday night, 2 = Sunday night ... 7 = Friday night.
    /// Before 5 in the morning it is still the previous evening's night.
    static func index(for date: Date, calendar: Calendar = .current) -> Int {
        var day = date
        if calendar.component(.hour, from: date) < 5 {
            day = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        }
        return calendar.component(.weekday, from: day) % 7 + 1
    }

    static var tonight: Int {
        #if DEBUG
        if let v = ProcessInfo.processInfo.environment["UITEST_NIGHT"], let n = Int(v) { return n }
        #endif
        return index(for: Date())
    }

    static func progress(offset: CGFloat, content: CGFloat, viewport: CGFloat) -> Double {
        let room = content - viewport
        guard room > 1 else { return 0 }
        return Double(min(1, max(0, offset / room)))
    }
}
