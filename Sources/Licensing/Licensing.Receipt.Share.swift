extension Licensing.Receipt {

    public struct Share: Swift.Sendable, Swift.Equatable {
        public let receipt: Swift.String
        public let currency: Swift.String
        public let part: Licensing.Pool.Part

        public init(receipt: Swift.String, currency: Swift.String, part: Licensing.Pool.Part) {
            self.receipt = receipt
            self.currency = currency
            self.part = part
        }
    }
}
