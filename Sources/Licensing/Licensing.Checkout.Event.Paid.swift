public import Cardinal
public import ISO_4217

extension Licensing.Checkout.Event {
    public struct Paid: Swift.Sendable, Swift.Equatable {
        public let payment: Swift.String
        public let licensee: Swift.String
        public let email: Licensing.Email
        public let plan: Swift.String
        public let term: Licensing.Grant.Term
        public let amount: Cardinal
        public let tax: Cardinal
        public let currency: ISO.`4217`.Code
        public let subscription: Swift.String?
        public let test: Swift.Bool
        public let holder: Swift.String?
        public let customer: Swift.String?
        public let intent: Swift.String?

        public init(
            payment: Swift.String,
            licensee: Swift.String,
            email: Licensing.Email,
            plan: Swift.String,
            term: Licensing.Grant.Term,
            amount: Cardinal,
            tax: Cardinal = 0,
            currency: ISO.`4217`.Code,
            subscription: Swift.String?,
            test: Swift.Bool,
            holder: Swift.String? = nil,
            customer: Swift.String? = nil,
            intent: Swift.String? = nil
        ) {
            self.holder = holder
            self.customer = customer
            self.tax = tax
            self.intent = intent
            self.payment = payment
            self.licensee = licensee
            self.email = email
            self.plan = plan
            self.term = term
            self.amount = amount
            self.currency = currency
            self.subscription = subscription
            self.test = test
        }
    }
}

extension Licensing.Checkout.Event.Paid: Swift.Hashable {}
