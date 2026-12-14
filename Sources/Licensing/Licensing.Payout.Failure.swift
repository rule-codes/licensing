extension Licensing.Payout {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Equatable {
        case unready
        case malformed
        case unavailable(Swift.Int)
    }
}
