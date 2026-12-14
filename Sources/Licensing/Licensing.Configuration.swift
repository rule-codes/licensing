import Byte
public import Crypto
public import IETF_RFC_3986
import IETF_RFC_4648

extension Licensing {
    public struct Configuration: Sendable {
        public var product: String
        public private(set) var compiled: Build
        public private(set) var keys: [Curve25519.Signing.PublicKey]
        public var build: Licensing.Build
        public var trial: Duration
        public private(set) var purchase: IETF.RFC.`3986`.URI
        public var resend: IETF.RFC.`3986`.URI
        public var support: IETF.RFC.`3986`.URI
        public var upgrade: IETF.RFC.`3986`.URI?

        public init(
            product: String,
            live: Curve25519.Signing.PublicKey,
            sandbox: Curve25519.Signing.PublicKey,
            _ compiled: Build,
            build: Licensing.Build,
            trial: Duration,
            purchase: IETF.RFC.`3986`.URI,
            resend: IETF.RFC.`3986`.URI,
            support: IETF.RFC.`3986`.URI,
            upgrade: IETF.RFC.`3986`.URI? = nil
        ) throws(Refusal) {
            guard Array(live.rawRepresentation) != Array(sandbox.rawRepresentation) else { throw .sandboxKey }
            if compiled == .release, Self.sandbox(purchase) { throw .sandboxPurchase(purchase) }
            self.product = product
            self.compiled = compiled
            self.keys = compiled == .release ? [live] : [live, sandbox]
            self.build = build
            self.trial = trial
            self.purchase = purchase
            self.resend = resend
            self.support = support
            self.upgrade = upgrade
        }

        public init(
            product: String,
            live: String,
            sandbox: String,
            _ compiled: Build,
            build: Licensing.Build,
            trial: Duration,
            purchase: IETF.RFC.`3986`.URI,
            resend: IETF.RFC.`3986`.URI,
            support: IETF.RFC.`3986`.URI,
            upgrade: IETF.RFC.`3986`.URI? = nil
        ) throws(Refusal) {
            let live = try Self.key(live)
            let sandbox = try Self.key(sandbox)
            try self.init(
                product: product,
                live: live,
                sandbox: sandbox,
                compiled,
                build: build,
                trial: trial,
                purchase: purchase,
                resend: resend,
                support: support,
                upgrade: upgrade
            )
        }
    }
}

extension Licensing.Configuration {
    static func key(_ base64: String) throws(Refusal) -> Curve25519.Signing.PublicKey {
        guard let raw = IETF.RFC.`4648`.Base64.decode(base64)?.map(\.bitPattern),
            // swift-linter:disable:next try optional
            // REASON: Curve25519.Signing.PublicKey(rawRepresentation:) throws untyped (swift-crypto), so no typed catch can name its error.
            let key = try? Curve25519.Signing.PublicKey(rawRepresentation: raw)
        else {
            throw .key(base64)
        }
        return key
    }

    static func sandbox(_ uri: IETF.RFC.`3986`.URI) -> Bool {
        uri.host?.registeredNameValue?.lowercased() == "buy.stripe.com" && (uri.path?.firstSegment ?? "").hasPrefix("test_")
    }

    public func license(_ key: Licensing.Key) throws(Licensing.Failure) -> Licensing.License {
        try Licensing.License(key, configuration: self)
    }

    public var scheme: Licensing.Scheme { .init(self) }
}
