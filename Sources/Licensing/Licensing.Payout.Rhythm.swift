extension Licensing.Payout {
    public enum Rhythm: Swift.String, Swift.Sendable, Swift.Hashable, Swift.CaseIterable {
        case monthly
        case quarterly
        case yearly
    }
}

extension Licensing.Payout.Rhythm {
    public var isInvoiced: Swift.Bool { self != .monthly }

    public var months: Swift.Int {
        switch self {
        case .monthly: 1
        case .quarterly: 3
        case .yearly: 12
        }
    }
}

extension Licensing.Payout.Rhythm: Swift.Comparable {
    public static func < (lhs: Self, rhs: Self) -> Swift.Bool { lhs.months < rhs.months }
}

extension Licensing.Payout.Rhythm: Swift.CustomStringConvertible {
    public var description: Swift.String { rawValue }
}
