public import Licensing
public import SQL
import SQL_Macros
package import Time

extension Licensing.Subscription {
    @Table("subscriptions")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let id: Swift.String
        public let holder: Swift.String
        public let customer: Swift.String
        public let price: Swift.String
        public let since: Swift.Int
        public let test: Swift.Bool
        public let until: Swift.Int?
        public let opened: Swift.Int?
        public let closed: Swift.Int?

        package init(
            id: Swift.String,
            holder: Swift.String,
            customer: Swift.String,
            price: Swift.String,
            since: Swift.Int,
            test: Swift.Bool,
            until: Swift.Int?,
            opened: Swift.Int?,
            closed: Swift.Int?
        ) {
            self.id = id
            self.holder = holder
            self.customer = customer
            self.price = price
            self.since = since
            self.test = test
            self.until = until
            self.opened = opened
            self.closed = closed
        }
    }
}

extension Licensing.Subscription.Record {
    package init(_ subscription: Licensing.Subscription) {
        self.init(
            id: subscription.id,
            holder: subscription.holder,
            customer: subscription.customer,
            price: subscription.price,
            since: Swift.Int(subscription.since.seconds),
            test: subscription.test,
            until: subscription.until.map { Swift.Int($0.seconds) },
            opened: subscription.opened.map { Swift.Int($0.seconds) },
            closed: subscription.closed.map { Swift.Int($0.seconds) }
        )
    }

    package static func of(_ id: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id) }
    }

    package static func held(by holder: Swift.String) -> SQL.Select<(), Self, ()> {
        Self.where { $0.holder.eq(holder) }.order { ($0.since.desc(), $0.id.desc()) }
    }

    package static func ending(_ id: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) && $0.until.is(nil) }.update { $0.until = #bind(Swift.Int?.some(Swift.Int(moment.seconds))) }
    }

    package static func opening(_ id: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) }.update { $0.opened = #bind(Swift.Int?.some(Swift.Int(moment.seconds))) }
    }

    package static func closing(_ id: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) }.update { $0.closed = #bind(Swift.Int?.some(Swift.Int(moment.seconds))) }
    }
}

extension Licensing.Subscription {
    package init(_ record: Record) {
        self.init(
            id: record.id,
            holder: record.holder,
            customer: record.customer,
            price: record.price,
            since: .init(secondsSinceUnixEpoch: Swift.Int64(record.since)),
            test: record.test,
            until: record.until.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) },
            opened: record.opened.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) },
            closed: record.closed.map { .init(secondsSinceUnixEpoch: Swift.Int64($0)) }
        )
    }
}
