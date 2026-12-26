public import Time

extension Licensing.Payout {
    public struct Redirection: Swift.Sendable, Swift.Equatable {
        public let account: Swift.String
        public let moment: Time.Instant
        public let mode: Licensing.Mode

        public init(account: Swift.String, moment: Time.Instant, mode: Licensing.Mode) {
            self.account = account
            self.moment = moment
            self.mode = mode
        }
    }
}

extension Licensing.Payout.Redirection: Swift.Hashable {}
