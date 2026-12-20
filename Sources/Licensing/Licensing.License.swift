import Byte
public import IETF_RFC_8032
public import IETF_RFC_8259
public import ISO_8601
public import Time

extension Licensing {
    public struct License: Hashable, Sendable {
        public var product: String
        public var email: Licensing.Email
        public var edition: String
        public var purchase: String
        public var issued: ISO.`8601`.CalendarDate
        // swift-linter:disable:next compound identifier
        // REASON: shape (a), a two-word property with no sibling sharing `updates`; it is also the signed payload's field name.
        public var updatesUntil: ISO.`8601`.CalendarDate

        public init(
            product: String,
            email: Licensing.Email,
            edition: String,
            purchase: String,
            issued: ISO.`8601`.CalendarDate,
            updatesUntil: ISO.`8601`.CalendarDate
        ) {
            self.product = product
            self.email = email
            self.edition = edition
            self.purchase = purchase
            self.issued = issued
            self.updatesUntil = updatesUntil
        }
    }
}

extension Licensing.License {
    public init(
        product: String,
        email: Licensing.Email,
        edition: String = "standard",
        purchase: String,
        at instant: Time.Instant
    ) {
        let updates: ISO.`8601`.Duration
        do throws(ISO.`8601`.Duration.Error) {
            updates = try ISO.`8601`.Duration(months: 12)
        } catch {
            preconditionFailure("a whole number of months is a duration")
        }
        do throws(ISO.`8601`.DateTime.Error) {
            let issued = try ISO.`8601`.DateTime(instant)
            let until = try issued.adding(updates)
            self.init(product: product, email: email, edition: edition, purchase: purchase, issued: issued.date, updatesUntil: until.date)
        } catch {
            preconditionFailure("\(instant) has no four-digit year")
        }
    }

    public init(_ key: Licensing.Key, verifiedWith verifier: IETF.RFC.`8032`.Ed25519.PublicKey, product: String) throws(Licensing.Failure) {
        guard verifier.isValidSignature(key.signature, for: key.payload) else { throw .forged }
        let value: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) {
            value = try IETF.RFC.`8259`.Decode.parse([Byte](bitPatterns: key.payload))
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
        product: String,
        build: Licensing.Build
    ) throws(Licensing.Failure) {
        try self.init(key, verifiedWith: verifier, product: product)
        guard Self.covers(self, build) else { throw .expired(updatesUntil: updatesUntil) }
    }

    public init(_ key: Licensing.Key, configuration: Licensing.Configuration) throws(Licensing.Failure) {
        guard let verifier = configuration.keys.first(where: { $0.isValidSignature(key.signature, for: key.payload) }) else {
            throw .forged
        }
        try self.init(key, verifiedWith: verifier, product: configuration.product, build: configuration.build)
    }

    static func covers(_ license: Self, _ build: Licensing.Build) -> Bool {
        build.features <= license.updatesUntil
    }

    public func covers(_ build: Licensing.Build) -> Bool {
        Self.covers(self, build)
    }
}

extension Licensing.License {
    public init?(_ value: IETF.RFC.`8259`.Value) {
        guard let product = value["product"]?.string, let email = value["email"]?.string,
            let edition = value["edition"]?.string, let purchase = value["purchase"]?.string,
            let issued = value["issued"]?.string.flatMap(ISO.`8601`.CalendarDate.init(extended:)),
            let updatesUntil = value["updatesUntil"]?.string.flatMap(ISO.`8601`.CalendarDate.init(extended:))
        else { return nil }
        self.init(product: product, email: Licensing.Email(email), edition: edition, purchase: purchase, issued: issued, updatesUntil: updatesUntil)
    }
}
