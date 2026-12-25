public import Time

extension Licensing.Refund {
    public struct Counted: Swift.Sendable, Swift.Equatable {
        public let refund: Licensing.Refund
        public let receipt: Licensing.Receipt?
        public let dependencies: [Swift.String]
        public let divided: Time.Instant?

        public init(refund: Licensing.Refund, receipt: Licensing.Receipt?, dependencies: [Swift.String], divided: Time.Instant?) {
            self.refund = refund
            self.receipt = receipt
            self.dependencies = dependencies
            self.divided = divided
        }
    }
}

extension Licensing.Refund.Counted: Swift.Hashable {}
