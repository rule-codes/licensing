public import Time

extension Licensing.Payout.Schedule {
    public struct Change: Swift.Sendable, Swift.Hashable {
        public let rhythm: Licensing.Payout.Rhythm
        public let since: Time.Instant

        public init(rhythm: Licensing.Payout.Rhythm, since: Time.Instant) {
            self.rhythm = rhythm
            self.since = since
        }
    }
}
