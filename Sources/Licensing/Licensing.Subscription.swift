import Product_Macro
public import Time

extension Licensing {
    @Memberwise
    public struct Subscription: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let holder: Swift.String
        public let customer: Swift.String
        public let price: Swift.String
        public let since: Time.Instant
        public let test: Swift.Bool
        public var until: Time.Instant?
        public var opened: Time.Instant?
        public var closed: Time.Instant?
    }
}

extension Licensing.Subscription: Swift.Hashable {}
