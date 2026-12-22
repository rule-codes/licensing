extension Licensing.Meter {
    public enum Event: Swift.Sendable, Swift.Equatable {
        case started(Licensing.Subscription)
        case ended(Licensing.Subscription)
        case other
    }
}

extension Licensing.Meter.Event: Swift.Hashable {}
