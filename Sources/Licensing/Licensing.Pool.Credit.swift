extension Licensing.Pool {
    public struct Credit: Swift.Sendable, Swift.Hashable {
        public let package: Swift.String
        public let creator: Licensing.Creator

        public init(package: Swift.String, creator: Licensing.Creator) {
            self.package = package
            self.creator = creator
        }
    }
}
