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
    public func entries(in pool: Licensing.Pool) throws(Cardinal.Error) -> [(moment: Time.Instant, net: Cardinal)] {
        guard payment != nil, pool.years > .one else { return [(moment, net)] }
        let years = try Swift.Int(pool.years)
        let last = Swift.Int128(moment.seconds) &+ (Swift.Int128(years) &- 1) &* Swift.Int128(Licensing.Pool.year)
        guard last <= Swift.Int128(Swift.Int64.max) else { throw .overflow }
        let (part, rest) = try Licensing.portion(of: net, .one, over: pool.years)
        return (0..<years).map { year in
            (
                Time.Instant(secondsSinceUnixEpoch: moment.seconds &+ Swift.Int64(year) &* Licensing.Pool.year),
                year == 0 ? part.add.saturating(rest) : part
            )
        }
    }

    public var net: Cardinal { amount.subtract.saturating(tax).subtract.saturating(fee) }
}

extension Licensing.Receipt {
    public func parts(returning net: Cardinal, after earlier: Cardinal, over dependencies: [Swift.String], in pool: Licensing.Pool) throws(Cardinal.Error) -> [Licensing.Pool.Part] {
        let whole = amount.subtract.saturating(tax)
        guard whole > .zero else { return [] }
        let before = Swift.min(earlier, whole)
        let after = Swift.min(try earlier.add.exact(net), whole)
        var parts: [Licensing.Pool.Part] = []
        for part in try credited(over: dependencies, in: pool) {
            let returned = try Licensing.portion(of: part.amount, before, over: whole).share
            let back = try Licensing.portion(of: part.amount, after, over: whole).share.subtract.saturating(returned)
            guard back > .zero else { continue }
            parts.append(Licensing.Pool.Part(package: part.package, creator: part.creator, amount: back))
        }
        return parts
    }

    private func credited(over dependencies: [Swift.String], in pool: Licensing.Pool) throws(Cardinal.Error) -> [Licensing.Pool.Part] {
        var sums: [Licensing.Pool.Part] = []
        for entry in try entries(in: pool) {
            for part in try Licensing.Pool.parts(of: entry.net, over: dependencies, in: pool) {
                guard let index = sums.firstIndex(where: { $0.package == part.package && $0.creator == part.creator }) else {
                    sums.append(part)
                    continue
                }
                sums[index] = Licensing.Pool.Part(package: part.package, creator: part.creator, amount: try sums[index].amount.add.exact(part.amount))
            }
        }
        return sums
    }

    public func refund(returning total: Cardinal, after earlier: [Licensing.Refund], at moment: Time.Instant) throws(Cardinal.Error) -> Licensing.Refund? {
        let returned = try Licensing.sum(earlier.lazy.map({ $0.amount }))
        let reached = Swift.min(total, amount)
        guard reached > returned else { return nil }
        let taxed = try Licensing.sum(earlier.lazy.map({ $0.tax }))
        let owed = try Licensing.portion(of: tax, reached, over: amount).share
        return Licensing.Refund(
            id: "\(id):\(reached)",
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
