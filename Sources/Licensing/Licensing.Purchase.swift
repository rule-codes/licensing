public import Cardinal

extension Licensing {
    public struct Purchase: Swift.Sendable, Swift.Equatable {
        public let plan: Swift.String
        public let label: Swift.String
        public let term: Licensing.Grant.Term
        public let amount: Cardinal
        public let currency: Swift.String
        public let paid: Swift.String
        public let left: Swift.String
        public let holder: Swift.String?
        public let email: Swift.String?
        public let company: Swift.String?

        public init(
            plan: Swift.String,
            label: Swift.String,
            term: Licensing.Grant.Term,
            amount: Cardinal,
            currency: Swift.String,
            paid: Swift.String,
            left: Swift.String,
            holder: Swift.String? = nil,
            email: Swift.String? = nil,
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
