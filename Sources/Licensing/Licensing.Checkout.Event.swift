public import Cardinal
public import ISO_4217

extension Licensing.Checkout {
    public enum Event: Swift.Sendable, Swift.Equatable {
        case paid(Paid)
        case received(id: Swift.String, subscription: Swift.String, amount: Cardinal, tax: Cardinal, currency: ISO.`4217`.Code, test: Swift.Bool)
        case refunded(intent: Swift.String, total: Cardinal, test: Swift.Bool)
        case ended(subscription: Swift.String)
        case other
    }
}

extension Licensing.Checkout.Event: Swift.Hashable {}
