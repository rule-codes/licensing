import Crypto
import IETF_RFC_3986
import Licensing
import Testing
import Time

@Suite struct `Revocations Tests` {
    static let live = Curve25519.Signing.PrivateKey()
    static let sandbox = Curve25519.Signing.PrivateKey()
    static let now = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
    static let license = Licensing.License(product: "ledger", email: Licensing.Email("buyer@example.org"), purchase: "cs_live_refunded", at: now)

    static func configuration(_ compiled: Licensing.Configuration.Build) throws -> Licensing.Configuration {
        try Licensing.Configuration(
            product: "ledger",
            live: live.publicKey,
            sandbox: sandbox.publicKey,
            compiled,
            build: Licensing.Build(version: "20261101")!,
            trial: .seconds(14 * 86_400),
            purchase: IETF.RFC.`3986`.URI("https://buy.stripe.com/live_1"),
            resend: IETF.RFC.`3986`.URI("https://coenttb.com/licenses/resend"),
            support: IETF.RFC.`3986`.URI("mailto:help@example.com")
        )
    }

    @Test func `a signed list reads back as itself, and revokes the purchases it names`() throws {
        let list = Licensing.Revocations(issued: Self.now, purchases: ["cs_live_refunded", "given_1"])
        let read = try Licensing.Revocations(list.signed(with: Self.live), configuration: Self.configuration(.release))
        #expect(read == list)
        #expect(read.revokes(Self.license))
        #expect(!read.revokes(Licensing.License(product: "ledger", email: Licensing.Email("b@example.org"), purchase: "cs_live_kept", at: Self.now)))
    }

    @Test func `a release build refuses a list the sandbox key signed, or anyone else`() throws {
        let list = Licensing.Revocations(issued: Self.now, purchases: [])
        #expect(throws: Licensing.Failure.forged) { try Licensing.Revocations(list.signed(with: Self.sandbox), configuration: Self.configuration(.release)) }
        #expect(throws: Licensing.Failure.forged) {
            try Licensing.Revocations(list.signed(with: Curve25519.Signing.PrivateKey()), configuration: Self.configuration(.debug))
        }
        #expect(throws: Never.self) { try Licensing.Revocations(list.signed(with: Self.sandbox), configuration: Self.configuration(.debug)) }
    }

    @Test func `a license key is no list, and a list is no license key`() throws {
        let key = try Licensing.Key(signing: Self.license, with: Self.live).description
        #expect(throws: Licensing.Failure.malformed) { try Licensing.Revocations(key, verifiedWith: [Self.live.publicKey]) }
        let list = try Licensing.Revocations(issued: Self.now, purchases: ["cs_live_refunded"]).signed(with: Self.live)
        #expect(throws: Licensing.Failure.malformed) { try Licensing.Key(list).license(verifiedWith: Self.live.publicKey, product: "ledger") }
    }

    @Test func `a revoked license no longer unlocks; without a list, or with one that does not name it, it does`() throws {
        let configuration = try Self.configuration(.release)
        let key = try Licensing.Key(signing: Self.license, with: Self.live).description
        let late = Self.now + .seconds(30 * 86_400)
        #expect(Licensing.Status(configuration, key: key, trialStart: Self.now, now: late) == .licensed(Self.license))
        let other = Licensing.Revocations(issued: late, purchases: ["cs_live_other"])
        #expect(Licensing.Status(configuration, key: key, trialStart: Self.now, now: late, revocations: other) == .licensed(Self.license))
        let revoking = Licensing.Revocations(issued: late, purchases: ["cs_live_refunded"])
        #expect(Licensing.Status(configuration, key: key, trialStart: Self.now, now: late, revocations: revoking) == .expired(.revoked))
    }

    @Test func `an app checks again a week after its last check, and keeps the newest list`() {
        #expect(Licensing.Revocations.due(checked: nil, now: Self.now))
        #expect(!Licensing.Revocations.due(checked: Self.now, now: Self.now + .seconds(7 * 86_400 - 1)))
        #expect(Licensing.Revocations.due(checked: Self.now, now: Self.now + .seconds(7 * 86_400)))
        #expect(Licensing.Revocations.due(checked: Self.now + .seconds(60), now: Self.now))
        let old = Licensing.Revocations(issued: Self.now, purchases: ["cs_live_refunded"])
        let older = Licensing.Revocations(issued: Self.now - .seconds(86_400), purchases: [])
        #expect(Licensing.Revocations.newest(old, older) == old)
        #expect(Licensing.Revocations.newest(older, old) == old)
        #expect(Licensing.Revocations.newest(nil, older) == older)
    }
}
