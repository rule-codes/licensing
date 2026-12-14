extension Licensing.Receipt {
    public struct Counted: Swift.Sendable, Swift.Equatable {
        public let receipt: Licensing.Receipt
        public let dependencies: [Swift.String]

        public init(receipt: Licensing.Receipt, dependencies: [Swift.String]) {
            self.receipt = receipt
            self.dependencies = dependencies
        }
    }
}
