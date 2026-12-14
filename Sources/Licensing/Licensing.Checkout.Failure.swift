extension Licensing.Checkout {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Equatable {
        case forged
        case malformed
        case unavailable(Swift.Int)
    }
}
