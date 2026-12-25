public import Cardinal
import Product_Macro
public import Time

extension Licensing.Meter {
    @Memberwise
    public struct Reading: Swift.Sendable, Swift.Equatable {
        public let event: Swift.String
        public let customer: Swift.String
        public let units: Cardinal
        public let identifier: Swift.String
        public let moment: Time.Instant
    }
}

extension Licensing.Meter.Reading: Swift.Hashable {}
