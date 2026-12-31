extension Licensing {
    public struct Unavailable: Swift.Error, Swift.Equatable {
        public init() {}
    }
}

extension Licensing.Unavailable: Swift.Hashable {}
