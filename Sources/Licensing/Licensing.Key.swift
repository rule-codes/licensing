import ASCII
import Byte
public import Crypto
import IETF_RFC_4648
import IETF_RFC_8259

extension Licensing {
    public struct Key: Hashable, Sendable {
        public var payload: [UInt8]
        public var signature: [UInt8]

        public init(payload: [UInt8], signature: [UInt8]) {
            self.payload = payload
            self.signature = signature
        }
    }
}

extension Licensing.Key: CustomStringConvertible {
    public var description: String { Self.base64url(payload) + "." + Self.base64url(signature) }
}

extension Licensing.Key {
    public init(signing license: Licensing.License, with key: Curve25519.Signing.PrivateKey) throws(Unsigned) {
        let payload = IETF.RFC.`8259`.Encode.encode(IETF.RFC.`8259`.Value(license), options: .init(sortKeys: true))
        // swift-linter:disable:next try optional
        // REASON: Curve25519.Signing.PrivateKey.signature(for:) throws untyped (swift-crypto), so no typed catch can name its error.
        guard let signature = try? key.signature(for: payload) else { throw Unsigned() }
        self.init(payload: payload, signature: Array(signature))
    }

    public init(_ text: String) throws(Licensing.Failure) {
        let compact = text.filter { !$0.isWhitespace }
        let parts = compact.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, let payload = Self.bytes(base64url: parts[0]), let signature = Self.bytes(base64url: parts[1]) else {
            throw .malformed
        }
        self.init(payload: payload, signature: signature)
    }

    public func license(verifiedWith key: Curve25519.Signing.PublicKey, product: String) throws(Licensing.Failure) -> Licensing.License {
        try Licensing.License(self, verifiedWith: key, product: product)
    }

    public func license(
        verifiedWith key: Curve25519.Signing.PublicKey,
        product: String,
        build: Licensing.Build
    ) throws(Licensing.Failure) -> Licensing.License {
        try Licensing.License(self, verifiedWith: key, product: product, build: build)
    }

    static func base64url(_ bytes: [UInt8]) -> String {
        let codes = IETF.RFC.`4648`.Base64.URL.encode(bytes.map(Byte.init(bitPattern:)))
        return String(decoding: codes.map(\.underlying), as: UTF8.self)
    }

    static func bytes(base64url text: Substring) -> [UInt8]? {
        let urlSafe = String(text.map { $0 == "+" ? "-" : $0 == "/" ? "_" : $0 })
        return IETF.RFC.`4648`.Base64.URL.decode(urlSafe)?.map(\.bitPattern)
    }
}
