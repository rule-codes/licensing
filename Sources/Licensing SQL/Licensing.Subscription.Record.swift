public import Licensing
public import SQL
import SQL_Macros
public import Time

extension Licensing.Subscription {
    @Table("subscriptions")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let id: Swift.String
        public let holder: Swift.String
        public let customer: Swift.String
        public let price: Swift.String
        @Column(as: Licensing.Seconds.self) public let since: Time.Instant
        public let test: Swift.Bool
        @Column(as: Licensing.Seconds?.self) public let until: Time.Instant?
        @Column(as: Licensing.Seconds?.self) public let opened: Time.Instant?
        @Column(as: Licensing.Seconds?.self) public let closed: Time.Instant?

        package init(
            id: Swift.String,
            holder: Swift.String,
            customer: Swift.String,
            price: Swift.String,
            since: Time.Instant,
            test: Swift.Bool,
            until: Time.Instant?,
            opened: Time.Instant?,
            closed: Time.Instant?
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
            since: subscription.since,
            test: subscription.test,
            until: subscription.until,
            opened: subscription.opened,
            closed: subscription.closed
        )
    }

    package static func of(_ id: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id) }
    }

    package static func held(by holder: Swift.String) -> SQL.Select<(), Self, ()> {
        Self.where { $0.holder.eq(holder) }.order { ($0.since.desc(), $0.id.desc()) }
    }

    package static func ending(_ id: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) && $0.until.is(nil) }.update { $0.until = #bind(Time.Instant?.some(moment)) }
    }

    package static func opening(_ id: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) }.update { $0.opened = #bind(Time.Instant?.some(moment)) }
    }

    package static func closing(_ id: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.id.eq(id) }.update { $0.closed = #bind(Time.Instant?.some(moment)) }
    }
}

extension Licensing.Subscription {
    package init(_ record: Record) {
        self.init(
            id: record.id,
            holder: record.holder,
            customer: record.customer,
            price: record.price,
            since: record.since,
            test: record.test,
            until: record.until,
            opened: record.opened,
            closed: record.closed
        )
    }
}

extension Licensing.Subscription.Record: Swift.Hashable {}
