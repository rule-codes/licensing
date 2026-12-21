public import Cardinal

extension Licensing.Checkout {
    public enum Event: Swift.Sendable, Swift.Equatable {
        case paid(Paid)
        case received(id: Swift.String, subscription: Swift.String, amount: Cardinal, tax: Cardinal, fee: Cardinal = 0, currency: Swift.String, test: Swift.Bool)
        case ended(subscription: Swift.String)
        case other
    }
}
