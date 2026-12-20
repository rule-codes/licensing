public import Licensing
public import SQL
import SQL_Macros
public import Time

extension Licensing.Receipt {
    @Table("receipts")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let id: Swift.String
        public let payment: Swift.String?
        public let subscription: Swift.String?
        public let amount: Swift.Int
        public let tax: Swift.Int
        public let currency: Swift.String
        @Column(as: Licensing.Seconds.self) public let moment: Time.Instant
        public let test: Swift.Bool

        package init(id: Swift.String, payment: Swift.String?, subscription: Swift.String?, amount: Swift.Int, tax: Swift.Int, currency: Swift.String, moment: Time.Instant, test: Swift.Bool) {
            self.id = id
            self.payment = payment
            self.subscription = subscription
            self.amount = amount
            self.tax = tax
            self.currency = currency
            self.moment = moment
            self.test = test
        }
    }
}

extension Licensing.Receipt.Record {
    package init(_ receipt: Licensing.Receipt) {
        self.init(
            id: receipt.id,
            payment: receipt.payment,
            subscription: receipt.subscription,
            amount: receipt.amount,
            tax: receipt.tax,
            currency: receipt.currency,
            moment: Time.Instant(secondsSinceUnixEpoch: Swift.Int64(receipt.moment)),
            test: receipt.test
        )
    }

    package static func of(_ id: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id) }
    }
}

extension Licensing.Receipt {
    package init(_ record: Record) {
        self.init(
            id: record.id,
            payment: record.payment,
            subscription: record.subscription,
            amount: record.amount,
            tax: record.tax,
            currency: record.currency,
            moment: Swift.Int(record.moment.seconds),
            test: record.test
        )
    }
}
