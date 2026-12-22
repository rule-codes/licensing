public import Cardinal
public import ISO_4217

extension Licensing {
    public struct Purchase: Swift.Sendable, Swift.Equatable {
        public let plan: Swift.String
        public let label: Swift.String
        public let term: Licensing.Grant.Term
        public let amount: Cardinal
        public let currency: ISO.`4217`.Code
        public let paid: Swift.String
        public let left: Swift.String
        public let holder: Swift.String?
        public let email: Licensing.Email?
        public let company: Swift.String?

        public init(
            plan: Swift.String,
            label: Swift.String,
            term: Licensing.Grant.Term,
            amount: Cardinal,
            currency: ISO.`4217`.Code,
            paid: Swift.String,
            left: Swift.String,
            holder: Swift.String? = nil,
            email: Licensing.Email? = nil,
            company: Swift.String? = nil
        ) {
            self.email = email
            self.company = company
            self.holder = holder
            self.plan = plan
            self.label = label
            self.term = term
            self.amount = amount
            self.currency = currency
            self.paid = paid
            self.left = left
        }
    }
}

extension Licensing.Purchase: Swift.Hashable {}
