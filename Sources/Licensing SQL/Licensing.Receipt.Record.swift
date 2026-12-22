import Cardinal
public import ISO_4217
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
        @Column(as: Licensing.Currency.self) public let currency: ISO.`4217`.Code
        @Column(as: Licensing.Seconds.self) public let moment: Time.Instant
        public let test: Swift.Bool
        public let intent: Swift.String?
        public let dependencies: Swift.String?
        @Column(as: Licensing.Seconds?.self) public let divided: Time.Instant?

        package init(
            id: Swift.String,
            payment: Swift.String?,
            subscription: Swift.String?,
            amount: Swift.Int,
            tax: Swift.Int,
            fee: Swift.Int,
            currency: ISO.`4217`.Code,
            moment: Time.Instant,
            test: Swift.Bool,
            intent: Swift.String?,
            dependencies: Swift.String?,
            divided: Time.Instant?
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
            self.dependencies = dependencies
            self.divided = divided
        }
    }
}

extension Licensing.Receipt.Record {
    package init(_ receipt: Licensing.Receipt, dependencies: [Swift.String] = []) {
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
            intent: receipt.intent,
            dependencies: dependencies.isEmpty ? nil : dependencies.joined(separator: "\n"),
            divided: dependencies.isEmpty ? nil : receipt.moment
        )
    }

    package static func paid(by intent: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.intent.eq(intent) }
    }

    package static func of(_ id: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.id.eq(id) }
    }

    package static func counting(from: Time.Instant, until: Time.Instant) -> SQL.Where<Self> {
        Self.where { $0.moment.lt(#bind(until)) && ($0.moment.gte(#bind(from)) || $0.divided.gte(#bind(from))) }
    }

    package static func dividing(payment: Swift.String, over dependencies: [Swift.String], at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.dependencies.is(nil) && $0.payment.eq(payment) }.dividing(over: dependencies, at: moment)
    }

    package static func dividing(subscription: Swift.String, over dependencies: [Swift.String], at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.dependencies.is(nil) && $0.subscription.eq(subscription) }.dividing(over: dependencies, at: moment)
    }

    package var list: [Swift.String] {
        (dependencies ?? "").split(separator: "\n").map(Swift.String.init)
    }
}

extension SQL.Where where From == Licensing.Receipt.Record {
    fileprivate func dividing(over dependencies: [Swift.String], at moment: Time.Instant) -> some SQL.Statement<()> {
        let lines = dependencies.joined(separator: "\n")
        return update {
            $0.dependencies = #bind(Swift.String?.some(lines))
            $0.divided = #bind(Time.Instant?.some(moment))
        }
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

extension Licensing.Receipt.Record: Swift.Hashable {}
