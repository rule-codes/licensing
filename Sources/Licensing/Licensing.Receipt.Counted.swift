public import Time

extension Licensing.Receipt {
    public struct Counted: Swift.Sendable, Swift.Equatable {
        public let receipt: Licensing.Receipt
        public let dependencies: [Swift.String]
        public let divided: Time.Instant?

        public init(receipt: Licensing.Receipt, dependencies: [Swift.String], divided: Time.Instant?) {
            self.receipt = receipt
            self.dependencies = dependencies
            self.divided = divided
        }
    }
}

extension Licensing.Receipt.Counted: Swift.Hashable {}
