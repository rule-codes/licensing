extension Licensing.Refund {
    public struct Counted: Swift.Sendable, Swift.Equatable {
        public let refund: Licensing.Refund
        public let dependencies: [Swift.String]

        public init(refund: Licensing.Refund, dependencies: [Swift.String]) {
            self.refund = refund
            self.dependencies = dependencies
        }
    }
}
