import Cardinal
public import ISO_4217
public import Licensing
public import SQL
import SQL_Macros
public import Time

extension Licensing.Grant {
    @Table("grants")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let payment: Swift.String
        public let number: Swift.String
        public let licensee: Swift.String
        public let email: Licensing.Email
        public let plan: Swift.String
        public let term: Swift.String
        public let amount: Swift.Int
        @Column(as: Licensing.Currency.self) public let currency: ISO.`4217`.Code
        @Column(as: Licensing.Seconds.self) public let since: Time.Instant
        public let subscription: Swift.String?
        public let test: Swift.Bool
        public let scope: Swift.String?
        @Column(as: Licensing.Seconds?.self) public let until: Time.Instant?
        public let dependencies: Swift.String
        @Column(as: Licensing.Seconds?.self) public let mailed: Time.Instant?
        @Column(as: Licensing.Seconds?.self) public let ended: Time.Instant?
        public let holder: Swift.String?
        public let customer: Swift.String?
        @Column(as: Licensing.Seconds?.self) public let reminded: Time.Instant?
        public let registrant: Swift.String?

        package init(
            payment: Swift.String,
            number: Swift.String,
            licensee: Swift.String,
            email: Licensing.Email,
            plan: Swift.String,
            term: Swift.String,
            amount: Swift.Int,
            currency: ISO.`4217`.Code,
            since: Time.Instant,
            subscription: Swift.String?,
            test: Swift.Bool,
            scope: Swift.String?,
            until: Time.Instant?,
            dependencies: Swift.String,
            mailed: Time.Instant?,
            ended: Time.Instant?,
            holder: Swift.String?,
            customer: Swift.String?,
            reminded: Time.Instant?,
            registrant: Swift.String?
        ) {
            self.reminded = reminded
            self.registrant = registrant
            self.holder = holder
            self.customer = customer
            self.payment = payment
            self.number = number
            self.licensee = licensee
            self.email = email
            self.plan = plan
            self.term = term
            self.amount = amount
            self.currency = currency
            self.since = since
            self.subscription = subscription
            self.test = test
            self.scope = scope
            self.until = until
            self.dependencies = dependencies
            self.mailed = mailed
            self.ended = ended
        }
    }
}

extension Licensing.Grant.Record {
    package init(_ grant: Licensing.Grant) {
        self.init(
            payment: grant.payment,
            number: grant.number,
            licensee: grant.licensee,
            email: grant.email,
            plan: grant.plan,
            term: grant.term.rawValue,
            amount: Swift.Int(clamping: grant.amount),
            currency: grant.currency,
            since: grant.since,
            subscription: grant.subscription,
            test: grant.test,
            scope: grant.scope,
            until: grant.until,
            dependencies: grant.dependencies.joined(separator: "\n"),
            mailed: grant.mailed,
            ended: grant.ended,
            holder: grant.holder,
            customer: grant.customer,
            reminded: grant.reminded,
            registrant: grant.registrant
        )
    }

    package static func held(by holder: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.holder.eq(holder) }
    }

    package static func lapsing(before moment: Time.Instant) -> SQL.Where<Self> {
        Self.where { $0.test.eq(false) && $0.reminded.is(nil) && $0.until.lt(#bind(Time.Instant?.some(moment))) }
    }

    package static func of(_ payment: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.payment.eq(payment) }
    }

    package static func renewed(by subscription: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.subscription.eq(subscription) }
    }

    package static func mailing(_ payment: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update { $0.mailed = #bind(Time.Instant?.some(moment)) }
    }

    package static func depending(_ payment: Swift.String, on dependencies: [Swift.String]) -> some SQL.Statement<()> {
        let lines = dependencies.joined(separator: "\n")
        return Self.where { $0.payment.eq(payment) }.update { $0.dependencies = #bind(lines) }
    }

    package static func extending(_ payment: Swift.String, until: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update {
            $0.until = #bind(Time.Instant?.some(until))
            $0.reminded = #bind(Time.Instant?.none)
        }
    }

    package static func reminding(_ payment: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update { $0.reminded = #bind(Time.Instant?.some(moment)) }
    }

    package static func ending(_ payment: Swift.String, at moment: Time.Instant) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update { $0.ended = #bind(Time.Instant?.some(moment)) }
    }
}

extension Licensing.Grant {
    package init(_ record: Record) {
        self.init(
            number: record.number,
            licensee: record.licensee,
            email: record.email,
            plan: record.plan,
            term: Term(rawValue: record.term) ?? .once,
            amount: Cardinal(Swift.UInt(clamping: record.amount)),
            currency: record.currency,
            since: record.since,
            payment: record.payment,
            subscription: record.subscription,
            test: record.test,
            scope: record.scope,
            until: record.until,
            dependencies: record.dependencies.split(separator: "\n").map(Swift.String.init),
            mailed: record.mailed,
            ended: record.ended,
            holder: record.holder,
            customer: record.customer,
            registrant: record.registrant
        )
        self.reminded = record.reminded
    }
}

extension Licensing.Grant.Record: Swift.Hashable {}
