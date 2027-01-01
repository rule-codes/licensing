import Byte
import Cardinal
public import IETF_RFC_8032
public import IETF_RFC_8259
public import ISO_8601_1
public import Package
import Product_Macro
public import Time

extension Licensing {
    @Memberwise
    public struct License: Hashable, Sendable {
        public var product: Package.Product.Name
        public var email: Licensing.Email
        public var edition: String
        public var purchase: String
        public var issued: ISO.`8601`.`1`.CalendarDate
        public var until: ISO.`8601`.`1`.CalendarDate
    }
}

extension Licensing.License {
    public init(
        product: Package.Product.Name,
        email: Licensing.Email,
        edition: String = "standard",
        purchase: String,
        at instant: Time.Instant
    ) throws(ISO.`8601`.`1`.CalendarDate.Error) {
        let issued = try ISO.`8601`.`1`.CalendarDate(instant, in: .identity)
        let year = issued.year &+ 1
        let last = Int(bitPattern: ISO.`8601`.`1`.CalendarDate.numberOfDays(inMonth: issued.month, year: year))
        let until = try ISO.`8601`.`1`.CalendarDate(year: year, month: issued.month, day: min(issued.day, last))
        self.init(product: product, email: email, edition: edition, purchase: purchase, issued: issued, until: until)
    }

    public init(_ key: Licensing.Key, verifiedWith verifier: IETF.RFC.`8032`.Ed25519.PublicKey, product: Package.Product.Name) throws(Licensing.Failure) {
        guard verifier.isValidSignature(key.signature, for: [UInt8](bitPatterns: key.payload)) else { throw .forged }
        let value: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) {
            value = try IETF.RFC.`8259`.Decode.parse(key.payload)
        } catch {
            throw .malformed
        }
        guard let license = Licensing.License(value) else { throw .malformed }
        guard license.product == product else { throw .otherProduct(license.product) }
        self = license
    }

    public init(
        _ key: Licensing.Key,
        verifiedWith verifier: IETF.RFC.`8032`.Ed25519.PublicKey,
        product: Package.Product.Name,
        build: Licensing.Build
    ) throws(Licensing.Failure) {
        try self.init(key, verifiedWith: verifier, product: product)
        guard Self.covers(self, build) else { throw .expired(until: until) }
    }

    public init(_ key: Licensing.Key, configuration: Licensing.Configuration) throws(Licensing.Failure) {
        guard let verifier = configuration.keys.first(where: { $0.isValidSignature(key.signature, for: [UInt8](bitPatterns: key.payload)) }) else {
            throw .forged
        }
        try self.init(key, verifiedWith: verifier, product: configuration.product, build: configuration.build)
    }

    static func covers(_ license: Self, _ build: Licensing.Build) -> Bool {
        build.features <= license.until
    }

    public func covers(_ build: Licensing.Build) -> Bool {
        Self.covers(self, build)
    }
}

extension Licensing.License {
    public init?(_ value: IETF.RFC.`8259`.Value) {
        guard let product = value["product"]?.string, let email = value["email"]?.string,
            let edition = value["edition"]?.string, let purchase = value["purchase"]?.string,
            let issued = value["issued"]?.string.flatMap(ISO.`8601`.`1`.CalendarDate.init(extended:)),
            let until = value["updatesUntil"]?.string.flatMap(ISO.`8601`.`1`.CalendarDate.init(extended:))
        else { return nil }
        self.init(product: Package.Product.Name(product), email: Licensing.Email(email), edition: edition, purchase: purchase, issued: issued, until: until)
    }
}
