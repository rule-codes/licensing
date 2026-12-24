public import ISO_8601_1
public import Time

extension Licensing.Payout {
    public struct Schedule: Swift.Sendable, Swift.Hashable {
        public let changes: [Change]

        public init(changes: [Change] = []) {
            self.changes = changes.sorted { $0.since < $1.since }
        }
    }
}

extension Licensing.Payout.Schedule {
    public var chosen: Licensing.Payout.Rhythm {
        changes.last?.rhythm ?? .monthly
    }

    public func rhythm(at moment: Time.Instant) -> Licensing.Payout.Rhythm {
        changes.last { $0.since <= moment }?.rhythm ?? .monthly
    }

    public func period(of moment: Time.Instant) throws(ISO.`8601`.`1`.CalendarDate.Error) -> Licensing.Payout.Period {
        try Licensing.Payout.Period(rhythm(at: moment), containing: moment)
    }

    public func closed(at moment: Time.Instant) throws(ISO.`8601`.`1`.CalendarDate.Error) -> Licensing.Payout.Period {
        try period(of: Time.Instant(secondsSinceUnixEpoch: period(of: moment).from.seconds - 1))
    }

    public func choosing(
        _ rhythm: Licensing.Payout.Rhythm,
        at moment: Time.Instant,
        paid: Time.Instant?
    ) throws(ISO.`8601`.`1`.CalendarDate.Error) -> Change {
        guard paid != nil || !rhythm.isInvoiced else {
            return Change(rhythm: rhythm, since: Time.Instant(secondsSinceUnixEpoch: 0))
        }
        let reached = Swift.max(paid ?? moment, moment)
        let coarser = Swift.max(self.rhythm(at: reached), rhythm)
        let held = try Licensing.Payout.Period(coarser, containing: reached)
        return Change(rhythm: rhythm, since: held.from == reached ? reached : held.until)
    }
}
