public import Licensing
public import SQL
import SQL_Macros

extension Licensing.Grant {
    @Table("grants")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let payment: Swift.String
        public let number: Swift.String
        public let licensee: Swift.String
        public let email: Swift.String
        public let plan: Swift.String
        public let term: Swift.String
        public let amount: Swift.Int
        public let currency: Swift.String
        public let since: Swift.Int
        public let subscription: Swift.String?
        public let test: Swift.Bool
        public let scope: Swift.String?
        public let until: Swift.Int?
        public let dependencies: Swift.String
        public let mailed: Swift.Int?
        public let ended: Swift.Int?
        public let holder: Swift.String?
        public let customer: Swift.String?
        public let reminded: Swift.Int?

        package init(
            payment: Swift.String,
            number: Swift.String,
            licensee: Swift.String,
            email: Swift.String,
            plan: Swift.String,
            term: Swift.String,
            amount: Swift.Int,
            currency: Swift.String,
            since: Swift.Int,
            subscription: Swift.String?,
            test: Swift.Bool,
            scope: Swift.String?,
            until: Swift.Int?,
            dependencies: Swift.String,
            mailed: Swift.Int?,
            ended: Swift.Int?,
            holder: Swift.String?,
            customer: Swift.String?,
            reminded: Swift.Int?
        ) {
            self.reminded = reminded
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
            amount: grant.amount,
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
            reminded: grant.reminded
        )
    }

    package static func held(by holder: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.holder.eq(holder) }
    }

    package static func of(_ payment: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.payment.eq(payment) }
    }

    package static func renewed(by subscription: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.subscription.eq(subscription) }
    }

    package static func mailing(_ payment: Swift.String, at moment: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update { $0.mailed = #bind(moment) }
    }

    package static func depending(_ payment: Swift.String, on dependencies: [Swift.String]) -> some SQL.Statement<()> {
        let lines = dependencies.joined(separator: "\n")
        return Self.where { $0.payment.eq(payment) }.update { $0.dependencies = #bind(lines) }
    }

    package static func extending(_ payment: Swift.String, until: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update {
            $0.until = #bind(until)
            $0.reminded = #bind(Swift.Int?.none)
        }
    }

    package static func reminding(_ payment: Swift.String, at moment: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update { $0.reminded = #bind(moment) }
    }

    package static func ending(_ payment: Swift.String, at moment: Swift.Int) -> some SQL.Statement<()> {
        Self.where { $0.payment.eq(payment) }.update { $0.ended = #bind(moment) }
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
            amount: record.amount,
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
            customer: record.customer
        )
        self.reminded = record.reminded
    }
}
