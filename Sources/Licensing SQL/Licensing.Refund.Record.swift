import Cardinal
public import ISO_4217
public import Licensing
public import SQL
import SQL_Macros
public import Time

extension Licensing.Refund {
    @Table("refunds")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let id: Swift.String
        public let receipt: Swift.String
        public let amount: Swift.Int
        public let tax: Swift.Int
        @Column(as: Licensing.Currency.self) public let currency: ISO.`4217`.Code
        @Column(as: Licensing.Seconds.self) public let moment: Time.Instant
        public let test: Swift.Bool

        package init(id: Swift.String, receipt: Swift.String, amount: Swift.Int, tax: Swift.Int, currency: ISO.`4217`.Code, moment: Time.Instant, test: Swift.Bool) {
            self.id = id
            self.receipt = receipt
            self.amount = amount
            self.tax = tax
            self.currency = currency
            self.moment = moment
            self.test = test
        }
    }
}

extension Licensing.Refund.Record {
    package init(_ refund: Licensing.Refund) {
        self.init(
            id: refund.id,
            receipt: refund.receipt,
            amount: Swift.Int(clamping: refund.amount),
            tax: Swift.Int(clamping: refund.tax),
            currency: refund.currency,
            moment: refund.moment,
            test: refund.test
        )
    }

    package static func of(_ id: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id) }
    }

    package static func returning(_ receipt: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.receipt.eq(receipt) }
    }

    package static func within(from: Time.Instant, until: Time.Instant) -> SQL.Where<Self> {
        Self.where { $0.moment.gte(#bind(from)) && $0.moment.lt(#bind(until)) }
    }
}

extension Licensing.Refund {
    package init(_ record: Record) {
        self.init(
            id: record.id,
            receipt: record.receipt,
            amount: Cardinal(Swift.UInt(clamping: record.amount)),
            tax: Cardinal(Swift.UInt(clamping: record.tax)),
            currency: record.currency,
            moment: record.moment,
            test: record.test
        )
    }
}

extension Licensing.Refund.Record: Swift.Hashable {}
