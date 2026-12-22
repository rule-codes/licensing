public import Cardinal

extension Licensing {
    public struct Usage: Swift.Sendable, Swift.Equatable {
        public let holder: Swift.String
        public let day: Day
        public let units: Cardinal

        public init(holder: Swift.String, day: Day, units: Cardinal) {
            self.holder = holder
            self.day = day
            self.units = units
        }
    }
}

extension Licensing.Usage: Swift.Hashable {}
