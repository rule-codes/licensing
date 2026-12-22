public import Time

extension Licensing.Usage {
    public struct Report: Swift.Sendable, Swift.Equatable {
        public let usage: Licensing.Usage
        public let subscription: Swift.String
        public let customer: Swift.String
        public var sent: Time.Instant?

        public init(usage: Licensing.Usage, subscription: Swift.String, customer: Swift.String, sent: Time.Instant? = nil) {
            self.usage = usage
            self.subscription = subscription
            self.customer = customer
            self.sent = sent
        }
    }
}

extension Licensing.Usage.Report {
    public var identifier: Swift.String {
        Swift.String("\(subscription)-\(usage.day.number)".suffix(100))
    }
}

extension Licensing.Usage.Report: Swift.Hashable {}
