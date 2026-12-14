import Cardinal
public import Licensing
public import SQL
import SQL_Macros
package import Time

extension Licensing.Usage {
    @Table("usage")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let holder: Swift.String
        public let day: Swift.Int
        public let units: Swift.Int
        public let subscription: Swift.String
        public let customer: Swift.String
        public let sent: Swift.Int?

        package init(holder: Swift.String, day: Swift.Int, units: Swift.Int, subscription: Swift.String, customer: Swift.String, sent: Swift.Int?) {
            self.holder = holder
            self.day = day
            self.units = units
            self.subscription = subscription
            self.customer = customer
            self.sent = sent
        }
    }
}

extension Licensing.Usage.Record {
    package init(_ report: Licensing.Usage.Report) {
        self.init(
            holder: report.usage.holder,
            day: report.usage.day.number,
            units: Swift.Int(clamping: report.usage.units),
            subscription: report.subscription,
            customer: report.customer,
            sent: report.sent.map { Swift.Int($0.seconds) }
        )
    }

    package static func of(_ holder: Swift.String, over day: Licensing.Usage.Day) -> SQL.Where<Self> {
        Self.where { $0.holder.eq(holder) && $0.day.eq(day.number) }
    }

    package static func sending(_ holder: Swift.String, over day: Licensing.Usage.Day, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.holder.eq(holder) && $0.day.eq(day.number) }.update { $0.sent = #bind(Swift.Int?.some(Swift.Int(moment.seconds))) }
    }
}

extension Licensing.Usage.Report {
    package init(_ record: Licensing.Usage.Record) {
        self.init(
            usage: .init(holder: record.holder, day: .init(number: record.day), units: Cardinal(Swift.UInt(clamping: record.units))),
            subscription: record.subscription,
            customer: record.customer,
            sent: record.sent.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) }
        )
    }
}
