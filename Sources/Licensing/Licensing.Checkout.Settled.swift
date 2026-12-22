public import Cardinal

extension Licensing.Checkout {
    public struct Settled: Swift.Sendable, Swift.Equatable {
        public let intent: Swift.String?
        public let fee: Cardinal

        public init(intent: Swift.String?, fee: Cardinal) {
            self.intent = intent
            self.fee = fee
        }
    }
}

extension Licensing.Checkout.Settled: Swift.Hashable {}
