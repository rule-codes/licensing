import Byte
public import Crypto
public import IETF_RFC_8259
public import Time

extension Licensing {
    public struct Revocations: Hashable, Sendable {
        public var issued: Time.Instant
        public var purchases: Set<String>

        public init(issued: Time.Instant, purchases: Set<String>) {
            self.issued = issued
            self.purchases = purchases
        }
    }
}

extension Licensing.Revocations {
    public static let interval: Swift.Duration = .seconds(7 * 86_400)

    public static func due(checked: Time.Instant?, now: Time.Instant) -> Bool {
        guard let checked, checked <= now else { return true }
        return now.seconds - checked.seconds >= interval.components.seconds
    }

    public init?(_ value: IETF.RFC.`8259`.Value) {
        guard value["kind"]?.string == "revocations", let issued = value["issued"]?.number?.int64,
            let purchases = value["purchases"]?.array
        else { return nil }
        var ids: Set<String> = []
        for purchase in purchases {
            guard let id = purchase.string else { return nil }
            ids.insert(id)
        }
        self.init(issued: Time.Instant(secondsSinceUnixEpoch: issued), purchases: ids)
    }

    public init(_ text: String, verifiedWith keys: [Curve25519.Signing.PublicKey]) throws(Licensing.Failure) {
        let signed = try Licensing.Key(text)
        guard keys.contains(where: { $0.isValidSignature(signed.signature, for: signed.payload) }) else { throw .forged }
        let value: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) {
            value = try IETF.RFC.`8259`.Decode.parse([Byte](bitPatterns: signed.payload))
        } catch {
            throw .malformed
        }
        guard let revocations = Self(value) else { throw .malformed }
        self = revocations
    }

    public init(_ text: String, configuration: Licensing.Configuration) throws(Licensing.Failure) {
        try self.init(text, verifiedWith: configuration.keys)
    }

    public func signed(with key: Curve25519.Signing.PrivateKey) throws(Licensing.Key.Unsigned) -> String {
        let value: IETF.RFC.`8259`.Value = [
            "kind": .string("revocations"),
            "issued": .number(IETF.RFC.`8259`.Number(Int(issued.seconds))),
            "purchases": .array(IETF.RFC.`8259`.Array(purchases.sorted().map(IETF.RFC.`8259`.Value.string))),
        ]
        let payload = IETF.RFC.`8259`.Encode.encode(value, options: .init(sortKeys: true))
        // swift-linter:disable:next try optional
        // REASON: Curve25519.Signing.PrivateKey.signature(for:) throws untyped (swift-crypto), so no typed catch can name its error.
        guard let signature = try? key.signature(for: payload) else { throw Licensing.Key.Unsigned() }
        return Licensing.Key(payload: payload, signature: Array(signature)).description
    }

    static func revokes(_ revocations: Self, _ license: Licensing.License) -> Bool {
        revocations.purchases.contains(license.purchase)
    }

    public func revokes(_ license: Licensing.License) -> Bool {
        Self.revokes(self, license)
    }

    public static func newest(_ kept: Self?, _ fetched: Self) -> Self {
        guard let kept, kept.issued > fetched.issued else { return fetched }
        return kept
    }
}
