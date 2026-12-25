public import Cardinal
public import ISO_4217
import Product_Macro

extension Licensing {
    @Memberwise
    public struct Purchase: Swift.Sendable, Swift.Equatable {
        public let plan: Swift.String
        public let label: Swift.String
        public let term: Licensing.Grant.Term
        public let amount: Cardinal
        public let currency: ISO.`4217`.Code
        public let paid: Swift.String
        public let left: Swift.String
        @Default(nil) public let holder: Swift.String?
        @Default(nil) public let email: Licensing.Email?
        @Default(nil) public let company: Swift.String?
    }
}

extension Licensing.Purchase: Swift.Hashable {}
