extension Licensing.Payout {
    public struct Paid: Swift.Sendable, Swift.Equatable {
        public let payout: Licensing.Payout
        public let reference: Swift.String

        public init(payout: Licensing.Payout, reference: Swift.String) {
            self.payout = payout
            self.reference = reference
        }
    }
}

extension Licensing.Payout.Paid: Swift.Hashable {}
