extension Licensing {
    public struct Creator: Swift.Sendable, Swift.Hashable, Swift.RawRepresentable {
        public let rawValue: Swift.String

        public init(rawValue: Swift.String) {
            self.rawValue = rawValue
        }
    }
}

extension Licensing.Creator: Swift.Comparable {
    public static func < (lhs: Self, rhs: Self) -> Swift.Bool { lhs.rawValue < rhs.rawValue }
}

extension Licensing.Creator: Swift.CustomStringConvertible {
    public var description: Swift.String { rawValue }
}
