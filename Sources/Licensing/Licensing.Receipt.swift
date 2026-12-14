extension Licensing {
    public struct Receipt: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let payment: Swift.String?
        public let subscription: Swift.String?
        public let amount: Swift.Int
        public let tax: Swift.Int
        public let currency: Swift.String
        public let moment: Swift.Int
        public let test: Swift.Bool

        public init(id: Swift.String, payment: Swift.String?, subscription: Swift.String?, amount: Swift.Int, tax: Swift.Int, currency: Swift.String, moment: Swift.Int, test: Swift.Bool) {
            self.id = id
            self.payment = payment
            self.subscription = subscription
            self.amount = amount
            self.tax = tax
            self.currency = currency
            self.moment = moment
            self.test = test
        }
    }
}

extension Licensing.Receipt {
    public func entries(in pool: Licensing.Pool) -> [(moment: Swift.Int, net: Swift.Int)] {
        let years = pool.span
        guard payment != nil, years > 1 else { return [(moment, net)] }
        let part = net / years
        return (0..<years).map { year in
            (moment + year * 365 * 86_400, year == 0 ? net - part * (years - 1) : part)
        }
    }

    public var net: Swift.Int { amount - tax }
}
