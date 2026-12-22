public import IETF_RFC_3986

extension Licensing.Configuration {
    public enum Refusal: Swift.Error, Equatable, Sendable {
        case key(String)
        case sandboxKey
        case sandboxPurchase(IETF.RFC.`3986`.URI)
    }
}

extension Licensing.Configuration.Refusal: Swift.Hashable {}
