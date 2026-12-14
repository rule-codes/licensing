extension Licensing.Checkout {
    public struct Delivery: Swift.Sendable, Swift.Equatable {
        public let body: [Swift.UInt8]
        public let signature: Swift.String?
        public let moment: Swift.Int

        public init(body: [Swift.UInt8], signature: Swift.String?, moment: Swift.Int) {
            self.body = body
            self.signature = signature
            self.moment = moment
        }
    }
}
