public import Cardinal
public import ISO_4217
public import Time

extension Licensing {
    public struct Refund: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let receipt: Swift.String
        public let amount: Cardinal
        public let tax: Cardinal
        public let currency: ISO.`4217`.Code
        public let moment: Time.Instant
        public let test: Swift.Bool

        public init(id: Swift.String, receipt: Swift.String, amount: Cardinal, tax: Cardinal = 0, currency: ISO.`4217`.Code, moment: Time.Instant, test: Swift.Bool) {
            self.id = id
            self.receipt = receipt
            self.amount = amount
            self.tax = tax
            self.currency = currency
            self.moment = moment
            self.test = test
        }
    }
}

extension Licensing.Refund {
    public var net: Cardinal { amount.subtract.saturating(tax) }
}

extension Licensing.Refund: Swift.Hashable {}
