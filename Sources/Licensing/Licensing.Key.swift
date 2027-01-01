import ASCII
public import Byte
import IETF_RFC_4648
public import IETF_RFC_8032
import IETF_RFC_8259
public import Package

extension Licensing {
    public struct Key: Hashable, Sendable {
        public var payload: [Byte]
        public var signature: [UInt8]

        public init(payload: [Byte], signature: [UInt8]) {
            self.payload = payload
            self.signature = signature
        }
    }
}

extension Licensing.Key: CustomStringConvertible {
    public var description: String { Self.base64url(payload) + "." + Self.base64url([Byte](bitPatterns: signature)) }
}

extension Licensing.Key {
    public init(signing license: Licensing.License, with key: IETF.RFC.`8032`.Ed25519.PrivateKey) {
        let payload: [Byte] = IETF.RFC.`8259`.Encode.encode(IETF.RFC.`8259`.Value(license), options: .init(sortKeys: true))
        self.init(payload: payload, signature: key.signature(for: [UInt8](bitPatterns: payload)).rawRepresentation)
    }

    public init(_ text: String) throws(Licensing.Failure) {
        let compact = text.filter { !$0.isWhitespace }
        let parts = compact.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, let payload = Self.bytes(base64url: parts[0]), let signature = Self.bytes(base64url: parts[1]) else {
            throw .malformed
        }
        self.init(payload: payload, signature: [UInt8](bitPatterns: signature))
    }

    public func license(verifiedWith key: IETF.RFC.`8032`.Ed25519.PublicKey, product: Package.Product.Name) throws(Licensing.Failure) -> Licensing.License {
        try Licensing.License(self, verifiedWith: key, product: product)
    }

    public func license(
        verifiedWith key: IETF.RFC.`8032`.Ed25519.PublicKey,
        product: Package.Product.Name,
        build: Licensing.Build
    ) throws(Licensing.Failure) -> Licensing.License {
        try Licensing.License(self, verifiedWith: key, product: product, build: build)
    }

    static func base64url(_ bytes: [Byte]) -> String {
        let codes = IETF.RFC.`4648`.Base64.URL.encode(bytes, padding: .omitted)
        return String(decoding: codes.map({ $0.underlying }), as: UTF8.self)
    }

    static func bytes(base64url text: Substring) -> [Byte]? {
        let urlSafe = String(text.map { $0 == "+" ? "-" : $0 == "/" ? "_" : $0 })
        return IETF.RFC.`4648`.Base64.URL.decode(urlSafe)
    }
}
