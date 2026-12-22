public import Cardinal

extension Licensing.Pool {
    public struct Part: Swift.Sendable, Swift.Equatable {
        public let package: Swift.String
        public let creator: Licensing.Creator?
        public let amount: Cardinal

        public init(package: Swift.String, creator: Licensing.Creator?, amount: Cardinal) {
            self.package = package
            self.creator = creator
            self.amount = amount
        }
    }
}

extension Licensing.Pool.Part: Swift.Hashable {}
