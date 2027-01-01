import Byte
import IETF_RFC_3986
import IETF_RFC_8032
import Licensing
import Testing
import Time
import Version

@Suite struct `Revocations Tests` {
    static let live = signer(5)
    static let sandbox = signer(6)
    static let now = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
    static let license = licensed(product: "ledger", email: Licensing.Email("buyer@example.org"), purchase: "cs_live_refunded", at: now)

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
        #expect(!read.revokes(licensed(product: "ledger", email: Licensing.Email("b@example.org"), purchase: "cs_live_kept", at: Self.now)))
    }

    @Test func `a release build refuses a list the sandbox key signed, or anyone else`() throws {
        let list = Licensing.Revocations(issued: Self.now, purchases: [])
        #expect(throws: Licensing.Failure.forged) { try Licensing.Revocations(list.signed(with: Self.sandbox), configuration: Self.configuration(.release)) }
        #expect(throws: Licensing.Failure.forged) {
            try Licensing.Revocations(list.signed(with: signer(7)), configuration: Self.configuration(.debug))
        }
        #expect(throws: Never.self) { try Licensing.Revocations(list.signed(with: Self.sandbox), configuration: Self.configuration(.debug)) }
    }

    @Test func `a license key is no list, and a list is no license key`() throws {
        let key = Licensing.Key(signing: Self.license, with: Self.live).description
        #expect(throws: Licensing.Failure.malformed) { try Licensing.Revocations(key, verifiedWith: [Self.live.publicKey]) }
        let list = Licensing.Revocations(issued: Self.now, purchases: ["cs_live_refunded"]).signed(with: Self.live)
        #expect(throws: Licensing.Failure.malformed) { try Licensing.Key(list).license(verifiedWith: Self.live.publicKey, product: "ledger") }
    }

    @Test func `a revoked license no longer unlocks; without a list, or with one that does not name it, it does`() throws {
        let configuration = try Self.configuration(.release)
        let key = Licensing.Key(signing: Self.license, with: Self.live).description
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

    @Test func `a check at the first moment a clock can give is long ago at the last one`() {
        #expect(Licensing.Revocations.due(checked: Time.Instant(secondsSinceUnixEpoch: .min), now: Time.Instant(secondsSinceUnixEpoch: .max)))
    }

    @Test func `a signed text that is no JSON, or names a purchase by anything but text, is malformed`() {
        for text in ["{", #"{"issued":1,"kind":"revocations","purchases":[1]}"#, #"{"issued":1,"kind":"other","purchases":[]}"#] {
            let payload = [Byte](utf8: text)
            let signed = Licensing.Key(payload: payload, signature: Self.live.signature(for: [UInt8](bitPatterns: payload)).rawRepresentation).description
            #expect(throws: Licensing.Failure.malformed) { try Licensing.Revocations(signed, verifiedWith: [Self.live.publicKey]) }
        }
    }

    @Test func `a check made this moment is not due, and of two lists of one moment the fetched one is kept`() {
        #expect(!Licensing.Revocations.due(checked: Self.now, now: Self.now))
        let kept = Licensing.Revocations(issued: Self.now, purchases: ["cs_live_kept"])
        let fetched = Licensing.Revocations(issued: Self.now, purchases: ["cs_live_fetched"])
        #expect(Licensing.Revocations.newest(kept, fetched) == fetched)
    }
}
