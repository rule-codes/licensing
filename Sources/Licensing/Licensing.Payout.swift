public import Cardinal
public import ISO_4217
import Product_Macro
import Time

extension Licensing {
    @Memberwise
    public struct Payout: Swift.Sendable, Swift.Equatable {
        public let creator: Licensing.Creator
        public let period: Period
        public let currency: ISO.`4217`.Code
        public let amount: Cardinal
        public let shares: [Licensing.Receipt.Share]
        public let test: Swift.Bool
    }
}

extension Licensing.Payout {
    public static func payouts(
        for creator: Licensing.Creator,
        in period: Period,
        of shares: [Licensing.Receipt.Share],
        minus refunds: [Licensing.Receipt.Share] = [],
        mode: Licensing.Mode = .live
    ) throws(Cardinal.Error) -> [Self] {
        let mine = shares.filter { $0.part.creator == creator }
        let grouped = Swift.Dictionary(grouping: mine, by: { $0.currency })
        let refunded = Swift.Dictionary(
            grouping: refunds.filter { $0.part.creator == creator },
            by: { $0.currency }
        )
        var payouts: [Self] = []
        for (currency, held) in grouped.sorted(by: { $0.key.value < $1.key.value }) {
            let gross = try Licensing.sum(held.lazy.map({ $0.part.amount }))
            let returned = try Licensing.sum((refunded[currency] ?? []).lazy.map({ $0.part.amount }))
            let amount = gross.subtract.saturating(returned)
            guard amount > .zero else { continue }
            payouts.append(Self(creator: creator, period: period, currency: currency, amount: amount, shares: held, test: mode == .test))
        }
        return payouts
    }

    public var key: Swift.String {
        "payout-\(creator)-\(period.from.seconds)-\(period.until.seconds)-\(currency.value.lowercased())\(test ? "-test" : "")"
    }
}

extension Licensing.Payout: Swift.Hashable {}
