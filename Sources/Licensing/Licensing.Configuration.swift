import Byte
public import IETF_RFC_3986
import IETF_RFC_4648
public import IETF_RFC_8032
public import Package

extension Licensing {
    public struct Configuration: Sendable {
        public var product: Package.Product.Name
        public private(set) var compiled: Build
        public private(set) var keys: [IETF.RFC.`8032`.Ed25519.PublicKey]
        public var build: Licensing.Build
        public var trial: Duration
        public private(set) var purchase: IETF.RFC.`3986`.URI
        public var resend: IETF.RFC.`3986`.URI
        public var support: IETF.RFC.`3986`.URI
        public var upgrade: IETF.RFC.`3986`.URI?

        public init(
            product: Package.Product.Name,
            live: IETF.RFC.`8032`.Ed25519.PublicKey,
            sandbox: IETF.RFC.`8032`.Ed25519.PublicKey,
            _ compiled: Build,
            build: Licensing.Build,
            trial: Duration,
            purchase: IETF.RFC.`3986`.URI,
            resend: IETF.RFC.`3986`.URI,
            support: IETF.RFC.`3986`.URI,
            upgrade: IETF.RFC.`3986`.URI? = nil
        ) throws(Refusal) {
            guard live != sandbox else { throw .sandboxKey }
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
            product: Package.Product.Name,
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
    static func key(_ base64: String) throws(Refusal) -> IETF.RFC.`8032`.Ed25519.PublicKey {
        guard let raw = IETF.RFC.`4648`.Base64.decode(base64)?.map({ $0.bitPattern }) else { throw .key(base64) }
        do throws(IETF.RFC.`8032`.Ed25519.Error) {
            return try IETF.RFC.`8032`.Ed25519.PublicKey(rawRepresentation: raw)
        } catch {
            throw .key(base64)
        }
    }

    static func sandbox(_ uri: IETF.RFC.`3986`.URI) -> Bool {
        uri.host?.registeredNameValue?.lowercased() == "buy.stripe.com" && uri.path.firstSegment?.hasPrefix("test_") == true
    }

    public func license(_ key: Licensing.Key) throws(Licensing.Failure) -> Licensing.License {
        try Licensing.License(key, configuration: self)
    }

    public var scheme: Licensing.Scheme { .init(self) }
}

extension Licensing.Configuration: Swift.Equatable {}
extension Licensing.Configuration: Swift.Hashable {}
