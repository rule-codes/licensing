public import Cardinal
public import ISO_4217
import Product_Macro

extension Licensing.Checkout.Event {
    @Memberwise
    public struct Paid: Swift.Sendable, Swift.Equatable {
        public let payment: Swift.String
        public let licensee: Swift.String
        public let email: Licensing.Email
        public let plan: Swift.String
        public let term: Licensing.Grant.Term
        public let amount: Cardinal
        @Default(0) public let tax: Cardinal
        public let currency: ISO.`4217`.Code
        public let subscription: Swift.String?
        public let test: Swift.Bool
        @Default(nil) public let holder: Swift.String?
        @Default(nil) public let customer: Swift.String?
        @Default(nil) public let intent: Swift.String?
    }
}

extension Licensing.Checkout.Event.Paid: Swift.Hashable {}
