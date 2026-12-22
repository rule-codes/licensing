public import ISO_4217
public import Licensing
public import SQL
import SQL_Macros
public import Time

extension Licensing.Payout {
    @Table("payouts")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let creator: Licensing.Creator
        @Column(as: Licensing.Seconds.self) public let starts: Time.Instant
        @Column(as: Licensing.Seconds.self) public let ends: Time.Instant
        @Column(as: Licensing.Currency.self) public let currency: ISO.`4217`.Code
        public let test: Swift.Bool
        public let amount: Swift.Int
        public let reference: Swift.String
        @Column(as: Licensing.Seconds.self) public let paid: Time.Instant

        package init(creator: Licensing.Creator, starts: Time.Instant, ends: Time.Instant, currency: ISO.`4217`.Code, test: Swift.Bool, amount: Swift.Int, reference: Swift.String, paid: Time.Instant)
        {
            self.creator = creator
            self.starts = starts
            self.ends = ends
            self.currency = currency
            self.test = test
            self.amount = amount
            self.reference = reference
            self.paid = paid
        }
    }
}

extension Licensing.Payout.Record {
    package init(_ payout: Licensing.Payout, reference: Swift.String, paid: Time.Instant) {
        self.init(
            creator: payout.creator,
            starts: payout.period.from,
            ends: payout.period.until,
            currency: payout.currency,
            test: payout.test,
            amount: Swift.Int(clamping: payout.amount),
            reference: reference,
            paid: paid
        )
    }

    package static func latest(of creator: Licensing.Creator) -> SQL.SelectOf<Self> {
        Self.where { $0.creator.eq(creator) && $0.test.eq(false) }
            .order { $0.ends.desc() }
            .limit(1)
    }

    package static func of(_ payout: Licensing.Payout) -> SQL.Where<Self> {
        let (creator, starts, ends, currency, test) = (payout.creator, payout.period.from, payout.period.until, payout.currency, payout.test)
        return Self.where {
            $0.creator.eq(creator) && $0.starts.eq(#bind(starts)) && $0.ends.eq(#bind(ends)) && $0.currency.eq(#bind(currency)) && $0.test.eq(test)
        }
    }
}

extension Licensing.Payout.Record: Swift.Hashable {}
