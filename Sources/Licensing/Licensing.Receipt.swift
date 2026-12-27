public import Cardinal
public import ISO_4217
import Product_Macro
public import Time

extension Licensing {
    @Memberwise
    public struct Receipt: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let payment: Swift.String?
        public let subscription: Swift.String?
        public let amount: Cardinal
        public let tax: Cardinal
        @Default(0) public let fee: Cardinal
        public let currency: ISO.`4217`.Code
        public let moment: Time.Instant
        public let test: Swift.Bool
        @Default(nil) public let intent: Swift.String?
    }
}

extension Licensing.Receipt {
    public func entries(in pool: Licensing.Pool) -> [(moment: Time.Instant, net: Cardinal)] {
        let years = pool.span
        guard payment != nil, years > 1 else { return [(moment, net)] }
        let total = Swift.Int(clamping: net)
        let part = total / years
        return (0..<years).map { year in
            (
                Time.Instant(secondsSinceUnixEpoch: moment.seconds + Swift.Int64(year * 365 * 86_400)),
                Cardinal(Swift.UInt(year == 0 ? total - part * (years - 1) : part))
            )
        }
    }

    public var net: Cardinal { amount.subtract.saturating(tax).subtract.saturating(fee) }
}

extension Licensing.Receipt {
    public func parts(returning net: Cardinal, after earlier: Cardinal, over dependencies: [Swift.String], in pool: Licensing.Pool) throws(Cardinal.Error) -> [Licensing.Pool.Part] {
        let whole = Swift.UInt(Swift.Int(clamping: amount.subtract.saturating(tax)))
        guard whole > 0 else { return [] }
        let before = Swift.min(Swift.UInt(Swift.Int(clamping: earlier)), whole)
        let after = Swift.min(Swift.UInt(Swift.Int(clamping: try earlier.add.exact(net))), whole)
        return try credited(over: dependencies, in: pool).compactMap { part in
            let credit = Swift.UInt(Swift.Int(clamping: part.amount))
            let back = whole.dividingFullWidth(credit.multipliedFullWidth(by: after)).quotient - whole.dividingFullWidth(credit.multipliedFullWidth(by: before)).quotient
            guard back > 0 else { return nil }
            return Licensing.Pool.Part(package: part.package, creator: part.creator, amount: Cardinal(back))
        }
    }

    private func credited(over dependencies: [Swift.String], in pool: Licensing.Pool) throws(Cardinal.Error) -> [Licensing.Pool.Part] {
        var sums: [Licensing.Pool.Part] = []
        for part in entries(in: pool).lazy.flatMap({ Licensing.Pool.parts(of: $0.net, over: dependencies, in: pool) }) {
            guard let index = sums.firstIndex(where: { $0.package == part.package && $0.creator == part.creator }) else {
                sums.append(part)
                continue
            }
            sums[index] = Licensing.Pool.Part(package: part.package, creator: part.creator, amount: try sums[index].amount.add.exact(part.amount))
        }
        return sums
    }

    public func refund(returning total: Cardinal, after earlier: [Licensing.Refund], at moment: Time.Instant) throws(Cardinal.Error) -> Licensing.Refund? {
        let returned = try Licensing.sum(earlier.lazy.map(\.amount))
        let reached = total < amount ? total : amount
        guard reached > returned, amount > .zero else { return nil }
        let taxed = try Licensing.sum(earlier.lazy.map(\.tax))
        let owed = Cardinal(UInt(clamping: Swift.Int(clamping: tax) * Swift.Int(clamping: reached) / Swift.Int(clamping: amount)))
        return Licensing.Refund(
            id: "\(id):\(Swift.Int(clamping: reached))",
            receipt: id,
            amount: reached.subtract.saturating(returned),
            tax: owed.subtract.saturating(taxed),
            currency: currency,
            moment: moment,
            test: test
        )
    }
}

extension Licensing.Receipt: Swift.Hashable {}
