public import Cardinal
public import Time

extension Licensing {
    public struct Receipt: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let payment: Swift.String?
        public let subscription: Swift.String?
        public let amount: Cardinal
        public let tax: Cardinal
        public let fee: Cardinal
        public let currency: Swift.String
        public let moment: Time.Instant
        public let test: Swift.Bool

        public init(
            id: Swift.String,
            payment: Swift.String?,
            subscription: Swift.String?,
            amount: Cardinal,
            tax: Cardinal,
            fee: Cardinal = 0,
            currency: Swift.String,
            moment: Time.Instant,
            test: Swift.Bool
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
