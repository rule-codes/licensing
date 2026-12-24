#if Shop
    public import Licensing
    public import Mail

    extension Licensing.Shop {
        public enum Failure: Swift.Error, Hashable, Sendable {
            case provider(Licensing.Checkout.Failure)
            case mail(Mail.Undelivered)
        }
    }

    extension Licensing.Shop.Failure: CustomStringConvertible {
        public var description: String {
            switch self {
            case .provider(.unavailable(0)): "the payment provider did not answer"
            case .provider(.unavailable(let status)): "the payment provider answered \(status)"
            case .provider(.malformed): "the payment provider answered what does not read"
            case .provider(.forged): "the payment provider did not sign this"
            case .mail(.unavailable): "the mail service did not answer"
            case .mail(.refused): "the mail service refused the letter"
            case .mail(.unsupported(let field)): "the letter cannot be sent with its \(field)"
            }
        }
    }
#endif
