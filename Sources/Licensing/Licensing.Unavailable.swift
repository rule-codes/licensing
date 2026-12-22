extension Licensing {
    public struct Unavailable: Swift.Error, Swift.Sendable, Swift.Equatable {
        public init() {}
    }
}

extension Licensing.Unavailable: Swift.Hashable {}
