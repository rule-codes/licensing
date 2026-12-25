public import Cardinal
public import ISO_4217
import Product_Macro
public import Time

extension Licensing {
    @Memberwise
    public struct Refund: Swift.Sendable, Swift.Equatable {
        public let id: Swift.String
        public let receipt: Swift.String
        public let amount: Cardinal
        @Default(0) public let tax: Cardinal
        public let currency: ISO.`4217`.Code
        public let moment: Time.Instant
        public let test: Swift.Bool
    }
}

extension Licensing.Refund {
    public var net: Cardinal { amount.subtract.saturating(tax) }
}

extension Licensing.Refund: Swift.Hashable {}
