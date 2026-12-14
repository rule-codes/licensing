import Licensing
import Stripe

extension Licensing.Checkout.Failure {
    init(_ failure: Stripe.Failure) {
        switch failure {
        case .refused(_, let status): self = .unavailable(Swift.Int(status.code))
        case .unreachable: self = .unavailable(0)
        case .unreadable: self = .malformed
        }
    }
}
