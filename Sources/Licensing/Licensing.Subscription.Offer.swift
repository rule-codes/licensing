extension Licensing.Subscription {
    public struct Offer: Swift.Sendable, Swift.Equatable {
        public let holder: Swift.String
        public let price: Swift.String
        public let paid: Swift.String
        public let left: Swift.String

        public init(holder: Swift.String, price: Swift.String, paid: Swift.String, left: Swift.String) {
            self.holder = holder
            self.price = price
            self.paid = paid
            self.left = left
        }
    }
}

extension Licensing.Subscription.Offer: Swift.Hashable {}
