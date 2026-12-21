public import Cardinal

extension Licensing.Pool {
    public struct Part: Swift.Sendable, Swift.Equatable {
        public let package: Swift.String
        public let creator: Swift.String?
        public let amount: Cardinal

        public init(package: Swift.String, creator: Swift.String?, amount: Cardinal) {
            self.package = package
            self.creator = creator
            self.amount = amount
        }
    }
}
