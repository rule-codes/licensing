public import ISO_8601

extension Licensing.Payout {
    public struct Period: Swift.Sendable, Swift.Hashable {
        public let from: Swift.Int
        public let until: Swift.Int

        public init(from: Swift.Int, until: Swift.Int) {
            self.from = from
            self.until = until
        }
    }
}

extension Licensing.Payout.Period {
    public init(_ month: ISO.`8601`.CalendarDate.Month) throws(ISO.`8601`.CalendarDate.Error) {
        let next = month.month == 12 ? (month.year + 1, 1) : (month.year, month.month + 1)
        let from = try ISO.`8601`.CalendarDate(year: month.year, month: month.month, day: 1)
        let until = try ISO.`8601`.CalendarDate(year: next.0, month: next.1, day: 1)
        self.init(from: from.daysSinceUnixEpoch * Self.day, until: until.daysSinceUnixEpoch * Self.day)
    }

    public static func month(of moment: Swift.Int) throws(ISO.`8601`.CalendarDate.Error) -> Self {
        let days = moment >= 0 ? moment / day : -((-moment + day - 1) / day)
        return try Self(ISO.`8601`.CalendarDate.Month(ISO.`8601`.CalendarDate(daysSinceUnixEpoch: days)))
    }

    public var previous: Self {
        get throws(ISO.`8601`.CalendarDate.Error) { try Self.month(of: from - 1) }
    }

    static let day = 86_400
}
