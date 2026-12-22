public import Cardinal

extension Licensing.Pool {
    public struct Package: Swift.Sendable, Swift.Equatable {
        public let name: Swift.String
        public let weight: Cardinal
        public let creators: [Licensing.Creator]

        public init(name: Swift.String, weight: Cardinal = Self.light, creators: [Licensing.Creator]) {
            self.name = name
            self.weight = weight
            self.creators = creators
        }
    }
}

extension Licensing.Pool.Package: Swift.Hashable {}
