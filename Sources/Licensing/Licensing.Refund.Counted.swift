public import Time

extension Licensing.Refund {
    public struct Counted: Swift.Sendable, Swift.Equatable {
        public let refund: Licensing.Refund
        public let dependencies: [Swift.String]
        public let divided: Time.Instant?

        public init(refund: Licensing.Refund, dependencies: [Swift.String], divided: Time.Instant?) {
            self.refund = refund
            self.dependencies = dependencies
            self.divided = divided
        }
    }
}

extension Licensing.Refund.Counted: Swift.Hashable {}
