import XCTest
@testable import Shema

final class ShemaTests: XCTestCase {
    private func date(_ day: Int, _ hour: Int) -> Date {
        // December 2026: the 20th is a Sunday, the 25th a Friday, the 26th a Saturday
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testWhichNight() {
        let cal = Calendar(identifier: .gregorian)
        XCTAssertEqual(Night.index(for: date(26, 22), calendar: cal), 1)  // Saturday night
        XCTAssertEqual(Night.index(for: date(27, 1), calendar: cal), 1)   // still Saturday night
        XCTAssertEqual(Night.index(for: date(20, 22), calendar: cal), 2)
        XCTAssertEqual(Night.index(for: date(25, 22), calendar: cal), 7)  // Friday night
        XCTAssertEqual(Night.index(for: date(26, 2), calendar: cal), 7)
    }

    func testReminderDays() {
        XCTAssertEqual(Reminder.weekdays(hour: 22, skipFriday: true), [1, 2, 3, 4, 5, 7])
        XCTAssertEqual(Reminder.weekdays(hour: 0, skipFriday: true), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(Reminder.weekdays(hour: 22, skipFriday: false).count, 7)
    }

    func testProgress() {
        XCTAssertEqual(Night.progress(offset: -20, content: 2000, viewport: 800), 0)
        XCTAssertEqual(Night.progress(offset: 600, content: 2000, viewport: 800), 0.5)
        XCTAssertEqual(Night.progress(offset: 5000, content: 2000, viewport: 800), 1)
        XCTAssertEqual(Night.progress(offset: 10, content: 300, viewport: 800), 0)
    }

    func testTextsComplete() {
        for n in Nusach.allCases {
            let blocks = Library.siddur(n).sections.flatMap(\.blocks)
            XCTAssertGreaterThan(blocks.count, 20, n.rawValue)
            XCTAssertEqual(Set(blocks.map(\.id)).count, blocks.count, "duplicate ids in \(n.rawValue)")
            for b in blocks {
                XCTAssertFalse(b.t.isEmpty)
                XCTAssertFalse(b.t.contains("<"), "markup left in \(n.rawValue) \(b.src)")
                XCTAssertFalse(b.t.contains("&"), "entity left in \(n.rawValue) \(b.src)")
            }
        }
        XCTAssertEqual(Library.siddur(.edot).sections.flatMap(\.blocks).compactMap(\.night), [1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(Library.siddur(.ashkenaz).sections.flatMap(\.blocks).filter { $0.times == 3 }.count, 5)
        XCTAssertEqual(Library.siddur(.sefard).sections.flatMap(\.blocks).filter { $0.times == 3 }.count, 5)
    }
}
