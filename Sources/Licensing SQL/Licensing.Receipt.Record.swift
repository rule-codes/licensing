import Cardinal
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
        public let fee: Swift.Int
        public let currency: Swift.String
        @Column(as: Licensing.Seconds.self) public let moment: Time.Instant
        public let test: Swift.Bool
        public let intent: Swift.String?

        package init(
            id: Swift.String,
            payment: Swift.String?,
            subscription: Swift.String?,
            amount: Swift.Int,
            tax: Swift.Int,
            fee: Swift.Int,
            currency: Swift.String,
            moment: Time.Instant,
            test: Swift.Bool,
            intent: Swift.String?
        ) {
            self.id = id
            self.payment = payment
            self.subscription = subscription
            self.amount = amount
            self.tax = tax
            self.fee = fee
            self.currency = currency
            self.moment = moment
            self.test = test
            self.intent = intent
        }
    }
}

extension Licensing.Receipt.Record {
    package init(_ receipt: Licensing.Receipt) {
        self.init(
            id: receipt.id,
            payment: receipt.payment,
            subscription: receipt.subscription,
            amount: Swift.Int(clamping: receipt.amount),
            tax: Swift.Int(clamping: receipt.tax),
            fee: Swift.Int(clamping: receipt.fee),
            currency: receipt.currency,
            moment: receipt.moment,
            test: receipt.test,
            intent: receipt.intent
        )
    }

    package static func paid(by intent: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.intent.eq(intent) }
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
            amount: Cardinal(Swift.UInt(clamping: record.amount)),
            tax: Cardinal(Swift.UInt(clamping: record.tax)),
            fee: Cardinal(Swift.UInt(clamping: record.fee)),
            currency: record.currency,
            moment: record.moment,
            test: record.test,
            intent: record.intent
        )
    }
}
