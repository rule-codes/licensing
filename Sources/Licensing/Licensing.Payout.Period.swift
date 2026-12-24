public import ISO_8601_1
public import Time

extension Licensing.Payout {
    public struct Period: Swift.Sendable, Swift.Hashable {
        public let from: Time.Instant
        public let until: Time.Instant

        public init(from: Time.Instant, until: Time.Instant) {
            self.from = from
            self.until = until
        }
    }
}

extension Licensing.Payout.Period {
    public init(_ month: ISO.`8601`.`1`.CalendarDate.Month) throws(ISO.`8601`.`1`.CalendarDate.Error) {
        let next = month.month == 12 ? (month.year + 1, 1) : (month.year, month.month + 1)
        let from = try ISO.`8601`.`1`.CalendarDate(year: month.year, month: month.month, day: 1)
        let until = try ISO.`8601`.`1`.CalendarDate(year: next.0, month: next.1, day: 1)
        self.init(from: Self.instant(of: from.daysSinceUnixEpoch), until: Self.instant(of: until.daysSinceUnixEpoch))
    }

    public init(_ rhythm: Licensing.Payout.Rhythm, containing moment: Time.Instant) throws(ISO.`8601`.`1`.CalendarDate.Error) {
        let seconds = Swift.Int(moment.seconds)
        let days = seconds >= 0 ? seconds / Self.day : -((-seconds + Self.day - 1) / Self.day)
        let month = try ISO.`8601`.`1`.CalendarDate.Month(ISO.`8601`.`1`.CalendarDate(daysSinceUnixEpoch: days))
        let first = (month.month - 1) / rhythm.months * rhythm.months + 1
        let last = first + rhythm.months
        let next = last > 12 ? (month.year + 1, last - 12) : (month.year, last)
        let from = try ISO.`8601`.`1`.CalendarDate(year: month.year, month: first, day: 1)
        let until = try ISO.`8601`.`1`.CalendarDate(year: next.0, month: next.1, day: 1)
        self.init(from: Self.instant(of: from.daysSinceUnixEpoch), until: Self.instant(of: until.daysSinceUnixEpoch))
    }

    public static func month(of moment: Time.Instant) throws(ISO.`8601`.`1`.CalendarDate.Error) -> Self {
        try Self(.monthly, containing: moment)
    }

    public var previous: Self {
        get throws(ISO.`8601`.`1`.CalendarDate.Error) { try Self.month(of: Time.Instant(secondsSinceUnixEpoch: from.seconds - 1)) }
    }

    static let day = 86_400

    static func instant(of days: Swift.Int) -> Time.Instant {
        Time.Instant(secondsSinceUnixEpoch: Swift.Int64(days * day))
    }
}
