public import Cardinal
public import ISO_4217
import JSON
public import Time

extension Licensing {
    public struct Grant: Swift.Sendable, Swift.Equatable {
        public let number: Swift.String
        public let licensee: Swift.String
        public let email: Licensing.Email
        public let plan: Swift.String
        public let term: Term
        public let amount: Cardinal
        public let currency: ISO.`4217`.Code
        public let since: Time.Instant
        public let payment: Swift.String
        public let subscription: Swift.String?
        public let test: Swift.Bool
        public let scope: Swift.String?
        public var until: Time.Instant?
        public var dependencies: [Swift.String]
        public var mailed: Time.Instant?
        public var ended: Time.Instant?
        public var reminded: Time.Instant?
        public let holder: Swift.String?
        public let customer: Swift.String?
        public let registrant: Swift.String?

        public init(
            number: Swift.String,
            licensee: Swift.String,
            email: Licensing.Email,
            plan: Swift.String,
            term: Term,
            amount: Cardinal,
            currency: ISO.`4217`.Code,
            since: Time.Instant,
            payment: Swift.String,
            subscription: Swift.String?,
            test: Swift.Bool,
            scope: Swift.String? = nil,
            until: Time.Instant? = nil,
            dependencies: [Swift.String] = [],
            mailed: Time.Instant? = nil,
            ended: Time.Instant? = nil,
            holder: Swift.String? = nil,
            customer: Swift.String? = nil,
            registrant: Swift.String? = nil
        ) {
            self.reminded = nil
            self.holder = holder
            self.customer = customer
            self.registrant = registrant
            self.number = number
            self.licensee = licensee
            self.email = email
            self.plan = plan
            self.term = term
            self.amount = amount
            self.currency = currency
            self.since = since
            self.payment = payment
            self.subscription = subscription
            self.test = test
            self.scope = scope
            self.until = until
            self.dependencies = dependencies
            self.mailed = mailed
            self.ended = ended
        }
    }
}

extension Licensing.Grant {
    public static func number(_ prefix: Swift.String, for payment: Swift.String) -> Swift.String {
        let plain = payment.utf8.filter { (0x30...0x39).contains($0) || (0x61...0x7A).contains($0) || (0x41...0x5A).contains($0) }
        return prefix + "-" + Swift.String(decoding: plain.suffix(8), as: Swift.UTF8.self).uppercased()
    }
}

extension Licensing.Grant {
    public static func dependencies(resolved: Swift.String) -> [Swift.String]? {
        let json: JSON
        do throws(JSON.Error) {
            json = try JSON.parse(resolved)
        } catch {
            return nil
        }
        guard let pins = json["pins"].array else { return nil }
        var names: Swift.Set<Swift.String> = []
        for pin in pins {
            guard let identity = Swift.String(pin["identity"] as JSON?), !identity.isEmpty, !identity.contains("\n") else { return nil }
            names.insert(identity)
        }
        return names.sorted()
    }
}

extension Licensing.Grant: Swift.Hashable {}
