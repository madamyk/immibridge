import Foundation

enum PhotoDateMode: String {
    case custom, recent, older
}

enum PhotoAge {
    static func cutoff(days: Int, now: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: -max(1, days), to: start) ?? .distantPast
    }

    static func matches(_ creation: Date?, before cutoff: Date) -> Bool {
        guard let creation else { return false }
        return creation < cutoff
    }
}
