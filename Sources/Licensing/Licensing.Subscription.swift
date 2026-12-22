public import Time

extension Licensing {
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

        public init(
            id: Swift.String,
            holder: Swift.String,
            customer: Swift.String,
            price: Swift.String,
            since: Time.Instant,
            test: Swift.Bool,
            until: Time.Instant? = nil,
            opened: Time.Instant? = nil,
            closed: Time.Instant? = nil
        ) {
            self.id = id
            self.holder = holder
            self.customer = customer
            self.price = price
            self.since = since
            self.test = test
            self.until = until
            self.opened = opened
            self.closed = closed
        }
    }
}

extension Licensing.Subscription: Swift.Hashable {}
