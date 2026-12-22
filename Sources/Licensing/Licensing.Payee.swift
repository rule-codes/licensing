extension Licensing {
    public struct Payee: Swift.Sendable, Swift.Hashable, Swift.RawRepresentable {
        public let rawValue: Swift.String

        public init(rawValue: Swift.String) {
            self.rawValue = rawValue
        }
    }
}

extension Licensing.Payee: Swift.CustomStringConvertible {
    public var description: Swift.String { rawValue }
}
