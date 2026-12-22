public import Cardinal
public import ISO_4217
import Time

extension Licensing {
    public struct Payout: Swift.Sendable, Swift.Equatable {
        public let creator: Licensing.Creator
        public let period: Period
        public let currency: ISO.`4217`.Code
        public let amount: Cardinal
        public let shares: [Licensing.Receipt.Share]
        public let test: Swift.Bool

        public init(creator: Licensing.Creator, period: Period, currency: ISO.`4217`.Code, amount: Cardinal, shares: [Licensing.Receipt.Share], test: Swift.Bool) {
            self.creator = creator
            self.period = period
            self.currency = currency
            self.amount = amount
            self.shares = shares
            self.test = test
        }
    }
}

extension Licensing.Payout {
    public static func payouts(
        for creator: Licensing.Creator,
        in period: Period,
        of shares: [Licensing.Receipt.Share],
        minus refunds: [Licensing.Receipt.Share] = [],
        mode: Licensing.Mode = .live
    ) -> [Self] {
        let mine = shares.filter { $0.part.creator == creator }
        let grouped = Swift.Dictionary(grouping: mine, by: \.currency)
        let refunded = Swift.Dictionary(
            grouping: refunds.filter { $0.part.creator == creator },
            by: \.currency
        )
        return grouped.sorted { $0.key.value < $1.key.value }.compactMap { currency, held in
            let gross = held.reduce(Cardinal.zero) { $0 + $1.part.amount }
            let returned = (refunded[currency] ?? []).reduce(Cardinal.zero) { $0 + $1.part.amount }
            let amount = gross.subtract.saturating(returned)
            guard amount > .zero else { return nil }
            return Self(creator: creator, period: period, currency: currency, amount: amount, shares: held, test: mode == .test)
        }
    }

    public var key: Swift.String {
        "payout-\(creator)-\(period.from.seconds)-\(period.until.seconds)-\(currency.value.lowercased())\(test ? "-test" : "")"
    }
}

extension Licensing.Payout: Swift.Hashable {}
