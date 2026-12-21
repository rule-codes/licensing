public import Cardinal

extension Licensing.Pool {
    public struct Package: Swift.Sendable, Swift.Equatable {
        public let name: Swift.String
        public let weight: Cardinal
        public let creators: [Swift.String]

        public init(name: Swift.String, weight: Cardinal = Self.light, creators: [Swift.String]) {
            self.name = name
            self.weight = weight
            self.creators = creators
        }
    }
}
