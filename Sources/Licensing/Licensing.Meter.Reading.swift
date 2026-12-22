public import Cardinal
public import Time

extension Licensing.Meter {
    public struct Reading: Swift.Sendable, Swift.Equatable {
        public let event: Swift.String
        public let customer: Swift.String
        public let units: Cardinal
        public let identifier: Swift.String
        public let moment: Time.Instant

        public init(event: Swift.String, customer: Swift.String, units: Cardinal, identifier: Swift.String, moment: Time.Instant) {
            self.event = event
            self.customer = customer
            self.units = units
            self.identifier = identifier
            self.moment = moment
        }
    }
}

extension Licensing.Meter.Reading: Swift.Hashable {}
