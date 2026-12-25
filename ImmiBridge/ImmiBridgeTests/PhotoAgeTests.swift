import Foundation
import Testing
@testable import ImmiBridge

@Test func fullCalendarDays() {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    func day(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
        cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
    let now = day(2026, 12, 25, 16)
    let cutoff = PhotoAge.cutoff(days: 30, now: now, calendar: cal)
    #expect(cutoff == day(2026, 11, 25))
    #expect(PhotoAge.matches(cutoff.addingTimeInterval(-0.1), before: cutoff))
    #expect(!PhotoAge.matches(cutoff, before: cutoff))
    #expect(!PhotoAge.matches(nil, before: cutoff))
    #expect(PhotoAge.matches(cutoff, before: PhotoAge.cutoff(days: 30, now: day(2026, 12, 26), calendar: cal)))
    #expect(PhotoAge.cutoff(days: 1, now: day(2024, 3, 1), calendar: cal) == day(2024, 2, 29))
    #expect(PhotoAge.cutoff(days: 1, now: day(2027, 1, 1), calendar: cal) == day(2026, 12, 31))
    #expect(PhotoAge.cutoff(days: 1, now: day(2026, 3, 30), calendar: cal) == day(2026, 3, 29))
    #expect(PhotoAge.cutoff(days: 1, now: day(2026, 10, 26), calendar: cal) == day(2026, 10, 25))
}
