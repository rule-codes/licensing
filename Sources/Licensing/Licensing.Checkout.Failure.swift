extension Licensing.Checkout {
    public enum Failure: Swift.Error, Swift.Equatable {
        case forged
        case malformed
        case unavailable(Swift.Int)
    }
}

extension Licensing.Checkout.Failure: Swift.Hashable {}
