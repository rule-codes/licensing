public import Licensing

extension Licensing.Metering {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Equatable {
        case forged
        case malformed
        case unavailable
        case subscribed
        case unsubscribed
    }
}

extension Licensing.Metering.Failure {
    init(_ failure: Licensing.Checkout.Failure) {
        switch failure {
        case .forged: self = .forged
        case .malformed: self = .malformed
        case .unavailable: self = .unavailable
        }
    }
}
