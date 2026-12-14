public import Time

extension Licensing.Usage {
    public struct Day: Swift.Sendable, Swift.Hashable {
        public let number: Swift.Int

        package init(number: Swift.Int) {
            self.number = number
        }

        public init(containing instant: Time.Instant) {
            self.number = Swift.Int((Swift.Double(instant.seconds) / 86_400).rounded(.down))
        }
    }
}
