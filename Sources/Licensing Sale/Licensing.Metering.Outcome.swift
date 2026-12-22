public import Licensing

extension Licensing.Metering {
    public enum Outcome: Swift.Sendable, Swift.Equatable {
        case started(Licensing.Subscription)
        case ended(Licensing.Subscription)
        case known(Licensing.Subscription)
        case ignored
    }
}

extension Licensing.Metering.Outcome: Swift.Hashable {}
