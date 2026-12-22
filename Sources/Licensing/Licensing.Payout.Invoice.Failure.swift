extension Licensing.Payout.Invoice {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Hashable {
        case unfinished
        case uninvoiced
        case unavailable
    }
}
