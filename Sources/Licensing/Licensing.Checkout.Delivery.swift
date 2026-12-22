public import Time

extension Licensing.Checkout {
    public struct Delivery: Swift.Sendable, Swift.Equatable {
        public let body: [Swift.UInt8]
        public let signature: Swift.String?
        public let moment: Time.Instant

        public init(body: [Swift.UInt8], signature: Swift.String?, moment: Time.Instant) {
            self.body = body
            self.signature = signature
            self.moment = moment
        }
    }
}

extension Licensing.Checkout.Delivery: Swift.Hashable {}
