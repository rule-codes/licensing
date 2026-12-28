extension Licensing.Subscription {
    public struct Page: Swift.Sendable, Swift.Equatable {
        public let subscriptions: [Licensing.Subscription]
        public let more: Swift.Bool

        public init(subscriptions: [Licensing.Subscription], more: Swift.Bool) {
            self.subscriptions = subscriptions
            self.more = more
        }
    }
}

extension Licensing.Subscription.Page: Swift.Hashable {}
