public import Cardinal
public import ISO_4217
public import Time

extension Licensing {
    public struct Receipt: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let payment: Swift.String?
        public let subscription: Swift.String?
        public let amount: Cardinal
        public let tax: Cardinal
        public let fee: Cardinal
        public let currency: ISO.`4217`.Code
        public let moment: Time.Instant
        public let test: Swift.Bool
        public let intent: Swift.String?

        public init(
            id: Swift.String,
            payment: Swift.String?,
            subscription: Swift.String?,
            amount: Cardinal,
            tax: Cardinal,
            fee: Cardinal = 0,
            currency: ISO.`4217`.Code,
            moment: Time.Instant,
            test: Swift.Bool,
            intent: Swift.String? = nil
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
    public func parts(returning net: Cardinal, after earlier: Cardinal, over dependencies: [Swift.String], in pool: Licensing.Pool) -> [Licensing.Pool.Part] {
        let whole = Swift.UInt(Swift.Int(clamping: amount.subtract.saturating(tax)))
        guard whole > 0 else { return [] }
        let before = Swift.min(Swift.UInt(Swift.Int(clamping: earlier)), whole)
        let after = Swift.min(Swift.UInt(Swift.Int(clamping: earlier + net)), whole)
        return credited(over: dependencies, in: pool).compactMap { part in
            let credit = Swift.UInt(Swift.Int(clamping: part.amount))
            let back = whole.dividingFullWidth(credit.multipliedFullWidth(by: after)).quotient - whole.dividingFullWidth(credit.multipliedFullWidth(by: before)).quotient
            guard back > 0 else { return nil }
            return Licensing.Pool.Part(package: part.package, creator: part.creator, amount: Cardinal(back))
        }
    }

    private func credited(over dependencies: [Swift.String], in pool: Licensing.Pool) -> [Licensing.Pool.Part] {
        entries(in: pool)
            .lazy
            .flatMap { Licensing.Pool.parts(of: $0.net, over: dependencies, in: pool) }
            .reduce(into: [Licensing.Pool.Part]()) { sums, part in
                guard let index = sums.firstIndex(where: { $0.package == part.package && $0.creator == part.creator }) else { return sums.append(part) }
                sums[index] = Licensing.Pool.Part(package: part.package, creator: part.creator, amount: sums[index].amount + part.amount)
            }
    }

    public func refund(returning total: Cardinal, after earlier: [Licensing.Refund], at moment: Time.Instant) -> Licensing.Refund? {
        let returned = earlier.reduce(Cardinal.zero) { $0 + $1.amount }
        let reached = total < amount ? total : amount
        guard reached > returned, amount > .zero else { return nil }
        let taxed = earlier.reduce(Cardinal.zero) { $0 + $1.tax }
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
