extension Licensing.Checkout.Settled {
    public enum Reference: Swift.Sendable, Swift.Equatable {
        case intent(Swift.String)
        case invoice(Swift.String)
    }
}

extension Licensing.Checkout.Settled.Reference: Swift.Hashable {}
