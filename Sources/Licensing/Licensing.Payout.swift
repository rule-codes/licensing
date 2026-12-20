extension Licensing {
    public struct Payout: Swift.Sendable, Swift.Equatable {
        public let creator: Swift.String
        public let period: Period
        public let currency: Swift.String
        public let amount: Swift.Int
        public let shares: [Licensing.Receipt.Share]
        public let test: Swift.Bool

        public init(creator: Swift.String, period: Period, currency: Swift.String, amount: Swift.Int, shares: [Licensing.Receipt.Share], test: Swift.Bool) {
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
    public static func payouts(for creator: Swift.String, in period: Period, of shares: [Licensing.Receipt.Share], mode: Licensing.Mode = .live) -> [Self] {
        let mine = shares.filter { $0.part.creator == creator }
        return Swift.Set(mine.map(\.currency)).sorted().compactMap { currency in
            let held = mine.filter { $0.currency == currency }
            let amount = held.reduce(0) { $0 + $1.part.amount }
            guard amount > 0 else { return nil }
            return Self(creator: creator, period: period, currency: currency, amount: amount, shares: held, test: mode == .test)
        }
    }

    public var key: Swift.String {
        "payout-\(creator)-\(period.from)-\(period.until)-\(currency)\(test ? "-test" : "")"
    }
}
