import ASCII
import Byte
import Cardinal
import Email
import IETF_RFC_3986
import IETF_RFC_4648
import IETF_RFC_6531
import IETF_RFC_8032
import IETF_RFC_8259
import ISO_8601_1
import Licensing
import Testing
import Time
import Version

private let buyer = Licensing.Email("buyer@example.com")

@Suite struct `License Tests` {
    static let key = signer(1)
    static let license = licensed(
        product: "ledger",
        email: buyer,
        purchase: "cs_test_1",
        at: Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
    )

    @Test func `a year of updates from the day of purchase`() {
        #expect(Self.license.issued.extended == "2026-10-30")
        #expect(Self.license.until.extended == "2027-10-30")
        #expect(Self.license.covers(Licensing.Build(version: "20271030")!))
        #expect(!Self.license.covers(Licensing.Build(version: "20271031")!))
    }

    @Test func `a security fix to covered features is covered whenever it is released, and a fix to later features is not`() {
        #expect(Self.license.covers(Licensing.Build(version: "20271030.20311030")!))
        #expect(!Self.license.covers(Licensing.Build(version: "20271031.20271101")!))
    }

    @Test func `a signed key reads back as its license, through the line breaks of an email`() throws {
        let text = Licensing.Key(signing: Self.license, with: Self.key).description
        let pasted = String(text.prefix(30)) + "\n  " + String(text.dropFirst(30)) + "\n"
        let license = try Licensing.Key(pasted).license(verifiedWith: Self.key.publicKey, product: "ledger", build: Licensing.Build(version: "20270101")!)
        #expect(license == Self.license)
    }

    @Test func `an altered key is forged`() throws {
        var key = Licensing.Key(signing: Self.license, with: Self.key)
        var other = Self.license
        other.until = ISO.`8601`.`1`.CalendarDate(extended: "2099-01-01")!
        key.payload = IETF.RFC.`8259`.Encode.encode(IETF.RFC.`8259`.Value(other))
        #expect(throws: Licensing.Failure.forged) { try key.license(verifiedWith: Self.key.publicKey, product: "ledger") }
    }

    @Test func `a key signed by another key is forged`() throws {
        let key = Licensing.Key(signing: Self.license, with: signer(2))
        #expect(throws: Licensing.Failure.forged) { try key.license(verifiedWith: Self.key.publicKey, product: "ledger") }
    }

    @Test func `a genuine key for another product or an older window is refused`() throws {
        let key = Licensing.Key(signing: Self.license, with: Self.key)
        #expect(throws: Licensing.Failure.otherProduct("ledger")) { try key.license(verifiedWith: Self.key.publicKey, product: "almanac") }
        #expect(throws: Licensing.Failure.expired(until: ISO.`8601`.`1`.CalendarDate(extended: "2027-10-30")!)) {
            try key.license(verifiedWith: Self.key.publicKey, product: "ledger", build: Licensing.Build(version: "20280101")!)
        }
    }

    @Test func `a signed payload that is no JSON is malformed`() {
        let payload = [Byte](utf8: "{")
        let key = Licensing.Key(payload: payload, signature: Self.key.signature(for: [UInt8](bitPatterns: payload)).rawRepresentation)
        #expect(throws: Licensing.Failure.malformed) { try key.license(verifiedWith: Self.key.publicKey, product: "ledger") }
    }

    @Test func `a key is written as base64url without padding`() {
        #expect(Licensing.Key(payload: [Byte](utf8: "fo"), signature: Array("f".utf8)).description == "Zm8.Zg")
    }

    @Test func `a key pasted in standard base64 reads as the key it was sent as`() throws {
        let sent = Licensing.Key(signing: Self.license, with: Self.key)
        let standard = String(sent.description.map { $0 == "-" ? "+" : $0 == "_" ? "/" : $0 })
        #expect(try Licensing.Key(standard) == sent)
    }

    @Test func `a key that swift-crypto signed keeps verifying`() throws {
        let live = "GX9rI+FshTLGq8g4+s1ep4m+DHaykgM0A5v6iz02jWE="
        let text = """
            eyJlZGl0aW9uIjoic3RhbmRhcmQiLCJlbWFpbCI6ImJ1eWVyQGV4YW1wbGUuY29tIiwiaXNzdWVkIjoiMjAyNi0xMC0zMCIsInByb2R1Y3QiOiJsZWRnZXIi\
            LCJwdXJjaGFzZSI6ImNzX2xpdmVfMSIsInVwZGF0ZXNVbnRpbCI6IjIwMjctMTAtMzAifQ.qgD7qXGcNO2_eA3msNokRqLUW8-9DWU6EEmgiA-R7A1yWOYap\
            MOzfD_lzaDUnJSpcmp2_PngQ7_6fpS_VwbgBQ
            """
        let configuration = try Licensing.Configuration(
            product: "ledger",
            live: live,
            sandbox: String(decoding: IETF.RFC.`4648`.Base64.encode(signer(4).publicKey.rawRepresentation.map(Byte.init(bitPattern:)), padding: .included).map(\.underlying), as: UTF8.self),
            .release,
            build: Licensing.Build(version: "20261101")!,
            trial: .seconds(14 * 86_400),
            purchase: try IETF.RFC.`3986`.URI("https://buy.stripe.com/live_1"),
            resend: try IETF.RFC.`3986`.URI("https://coenttb.com/licenses/resend"),
            support: try IETF.RFC.`3986`.URI("mailto:help@example.com")
        )
        let license = try configuration.license(Licensing.Key(text))
        #expect(license.purchase == "cs_live_1")
        #expect(license.until.extended == "2027-10-30")
        #expect(configuration.keys == [signer(0x2A).publicKey])
        #expect(Licensing.Key(signing: license, with: signer(0x2A)) == (try Licensing.Key(text)))
    }

    @Test func `text that is no key is malformed`() throws {
        #expect(throws: Licensing.Failure.malformed) { try Licensing.Key("hello") }
        #expect(throws: Licensing.Failure.malformed) { try Licensing.Key("a.b.c") }
    }
}

@Suite struct `Status Tests` {
    static let key = signer(3)
    static let sandbox = signer(4)
    static let now = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
    static var configuration: Licensing.Configuration { get throws { try Self.configuration(.release) } }
    static func configuration(
        _ compiled: Licensing.Configuration.Build,
        live: IETF.RFC.`8032`.Ed25519.PublicKey = key.publicKey,
        purchase: String = "https://buy.stripe.com/live_1"
    ) throws -> Licensing.Configuration {
        try Licensing.Configuration(
            product: "ledger",
            live: live,
            sandbox: sandbox.publicKey,
            compiled,
            build: Licensing.Build(version: "20261101")!,
            trial: .seconds(14 * 86_400),
            purchase: try IETF.RFC.`3986`.URI(purchase),
            resend: try IETF.RFC.`3986`.URI("https://coenttb.com/licenses/resend"),
            support: try IETF.RFC.`3986`.URI("mailto:help@example.com")
        )
    }
    static let license = licensed(product: "ledger", email: buyer, purchase: "cs_1", at: now)

    @Test func `the trial counts down, then ends`() throws {
        #expect(Licensing.Status(try Self.configuration, key: nil, trialStart: Self.now, now: Self.now) == .trial(daysLeft: 13))
        #expect(Licensing.Status(try Self.configuration, key: nil, trialStart: Self.now, now: Self.now + .seconds(13 * 86_400)) == .trial(daysLeft: 0))
        #expect(Licensing.Status(try Self.configuration, key: nil, trialStart: Self.now, now: Self.now + .seconds(14 * 86_400)) == .expired(nil))
    }

    @Test func `a trial over any two moments a clock can give is counted`() throws {
        let first = Time.Instant(secondsSinceUnixEpoch: .min)
        let last = Time.Instant(secondsSinceUnixEpoch: .max)
        #expect(Licensing.Status(try Self.configuration, key: nil, trialStart: first, now: last) == .expired(nil))
        #expect(Licensing.Status(try Self.configuration, key: nil, trialStart: last, now: first) == .trial(daysLeft: 13))
        #expect(Licensing.Status(try Self.configuration, key: nil, used: Cardinal.max) == .expired(nil))
    }

    @Test func `a kept key that covers this build licenses the app, even after the trial`() throws {
        let key = Licensing.Key(signing: Self.license, with: Self.key).description
        #expect(Licensing.Status(try Self.configuration, key: key, trialStart: Self.now - .seconds(100 * 86_400), now: Self.now) == .licensed(Self.license))
    }

    @Test func `a kept key that no longer covers this build says why once the trial is over`() throws {
        var configuration = try Self.configuration
        configuration.build = Licensing.Build(version: "20280101")!
        let key = Licensing.Key(signing: Self.license, with: Self.key).description
        #expect(
            Licensing.Status(configuration, key: key, trialStart: Self.now - .seconds(100 * 86_400), now: Self.now)
                == .expired(.expired(until: ISO.`8601`.`1`.CalendarDate(extended: "2027-10-30")!))
        )
    }

    @Test func `a clock set back before the trial began gives no extra days`() throws {
        #expect(Licensing.Status(try Self.configuration, key: nil, trialStart: Self.now, now: Self.now - .seconds(30 * 86_400)) == .trial(daysLeft: 13))
    }

    @Test func `a debug build trusts the sandbox key as well, a release build only the live key`() throws {
        let key = Licensing.Key(signing: Self.license, with: Self.sandbox).description
        #expect(Licensing.Status(try Self.configuration(.debug), key: key, trialStart: Self.now, now: Self.now) == .licensed(Self.license))
        #expect(Licensing.Status(try Self.configuration, key: key, trialStart: Self.now - .seconds(100 * 86_400), now: Self.now) == .expired(.forged))
    }

    @Test func `a release build refuses a sandbox purchase link, a debug build sells there`() throws {
        let link = "https://buy.stripe.com/test_5kQ00k5qlg6w1rxcRF7st0b"
        #expect(throws: Licensing.Configuration.Refusal.sandboxPurchase(try IETF.RFC.`3986`.URI(link))) { try Self.configuration(.release, purchase: link) }
        #expect(throws: Licensing.Configuration.Refusal.self) { try Self.configuration(.release, purchase: "https://BUY.stripe.com/test_x") }
        #expect(try Self.configuration(.debug, purchase: link).purchase.value == link)
        #expect(try Self.configuration(.release, purchase: "https://buy.stripe.com/5kQ00k5qlg6w").purchase.host?.registeredNameValue == "buy.stripe.com")
    }

    @Test func `a debug build is its own app, named ledger-dev in its links and its keychain`() throws {
        #expect(String(try Self.configuration(.debug).scheme) == "ledger-dev")
        #expect(String(try Self.configuration.scheme) == "ledger")
        #expect(String(Licensing.Scheme("ledger", .debug)) == "ledger-dev")
        #expect(String(Licensing.Scheme("ledger", .release)) == "ledger")
    }

    @Test func `an app is allowed while it is licensed or on trial`() {
        #expect(Licensing.Status.licensed(Self.license).allowed)
        #expect(Licensing.Status.trial(daysLeft: 0).allowed)
        #expect(!Licensing.Status.expired(nil).allowed)
    }

    @Test func `the sandbox key can never be the live key`() throws {
        #expect(throws: Licensing.Configuration.Refusal.sandboxKey) { try Self.configuration(.debug, live: Self.sandbox.publicKey) }
    }

    @Test(arguments: ["abc", "YWJj"]) func `a key that is not base64 of 32 bytes is refused`(_ text: String) throws {
        #expect(throws: Licensing.Configuration.Refusal.key(text)) {
            try Licensing.Configuration(
                product: "ledger",
                live: text,
                sandbox: String(decoding: IETF.RFC.`4648`.Base64.encode(Self.sandbox.publicKey.rawRepresentation.map(Byte.init(bitPattern:)), padding: .included).map(\.underlying), as: UTF8.self),
                .debug,
                build: Licensing.Build(version: "20261101")!,
                trial: .seconds(14 * 86_400),
                purchase: try IETF.RFC.`3986`.URI("https://buy.stripe.com/live_1"),
                resend: try IETF.RFC.`3986`.URI("https://coenttb.com/licenses/resend"),
                support: try IETF.RFC.`3986`.URI("mailto:help@example.com")
            )
        }
    }
}

@Suite struct `Day Tests` {
    @Test func `only exact yyyy-MM-dd days are days`() {
        #expect(ISO.`8601`.`1`.CalendarDate(extended: "2026-10-30") != nil)
        #expect(ISO.`8601`.`1`.CalendarDate(extended: "2028-02-29") != nil)
        #expect(ISO.`8601`.`1`.CalendarDate(extended: "2027-02-29") == nil)
        #expect(ISO.`8601`.`1`.CalendarDate(extended: "2026-1-5") == nil)
        #expect(ISO.`8601`.`1`.CalendarDate(extended: "2026-10-30T00") == nil)
    }

    @Test func `what is signed stays the payload as it has always been written`() throws {
        let payload = Licensing.Key(signing: `License Tests`.license, with: `License Tests`.key).payload
        #expect(
            String(decoding: payload, as: UTF8.self)
                == #"{"edition":"standard","email":"buyer@example.com","issued":"2026-10-30","product":"ledger","purchase":"cs_test_1","updatesUntil":"2027-10-30"}"#
        )
    }

    @Test func `a payload with a malformed day or address is no license`() throws {
        for payload in [
            #"{"edition":"standard","email":"buyer@example.com","issued":"2026-10-30","product":"p","purchase":"c","updatesUntil":"2027-10-3"}"#,
            #"{"edition":"standard","email":"buyer@example.com","issued":"2026-02-30","product":"p","purchase":"c","updatesUntil":"2027-10-30"}"#,
        ] {
            let value: IETF.RFC.`8259`.Value?
            do throws(IETF.RFC.`8259`.Error) {
                value = try IETF.RFC.`8259`.Decode.parse([Byte](utf8: payload))
            } catch {
                value = nil
            }
            #expect(value.flatMap(Licensing.License.init) == nil)
        }
    }

    @Test func `a license read from its payload is the license signed`() throws {
        let payload = Licensing.Key(signing: `License Tests`.license, with: `License Tests`.key).payload
        #expect(Licensing.License(try IETF.RFC.`8259`.Decode.parse(payload)) == `License Tests`.license)
    }

    @Test func `a purchase outside the years of four digits gives no license, and neither does one whose updates end there`() {
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.self) {
            try Licensing.License(product: "p", email: buyer, purchase: "c", at: Time.Instant(secondsSinceUnixEpoch: .max))
        }
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.yearOutOfRange(10_000)) {
            try Licensing.License(product: "p", email: buyer, purchase: "c", at: Time.Instant(secondsSinceUnixEpoch: 253_402_300_799))
        }
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.self) { try Licensing.Build(released: Time.Instant(secondsSinceUnixEpoch: 253_402_300_800)) }
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.self) { try Licensing.Build(released: Time.Instant(secondsSinceUnixEpoch: .min)) }
    }

    @Test func `a year of updates from a month's last day ends on the matching last day`() {
        let license = licensed(product: "p", email: buyer, purchase: "c", at: Time.Instant(secondsSinceUnixEpoch: 1_835_395_200))
        #expect(license.until.extended == "2029-02-28")
    }

    @Test func `an update is installed only when the license still covers it`() {
        let licensed = Licensing.Status.licensed(`License Tests`.license)
        #expect(licensed.installs(Licensing.Build(version: "20271030")!))
        #expect(!licensed.installs(Licensing.Build(version: "20271031")!))
        #expect(licensed.installs(Licensing.Build(version: "20271030.20300101")!))
        #expect(Licensing.Status.trial(daysLeft: 3).installs(Licensing.Build(version: "20300101")!))
        #expect(Licensing.Status.expired(nil).installs(Licensing.Build(version: "20300101")!))
    }
}

@Suite struct `Build Tests` {
    @Test func `a feature release is one day, a security fix its features' day and its own`() {
        let release = Licensing.Build(version: "20261102")
        #expect(release?.features == ISO.`8601`.`1`.CalendarDate(extended: "2026-11-02"))
        #expect(release?.release == ISO.`8601`.`1`.CalendarDate(extended: "2026-11-02"))
        let fix = Licensing.Build(version: "20261102.20280501")
        #expect(fix?.features == ISO.`8601`.`1`.CalendarDate(extended: "2026-11-02"))
        #expect(fix?.release == ISO.`8601`.`1`.CalendarDate(extended: "2028-05-01"))
    }

    @Test func `a later build of the same day counts on after its day, for a feature release and a fix alike`() {
        let rebuild = Licensing.Build(version: "20261103.1")
        #expect(rebuild?.features == ISO.`8601`.`1`.CalendarDate(extended: "2026-11-03"))
        #expect(rebuild?.release == ISO.`8601`.`1`.CalendarDate(extended: "2026-11-03"))
        #expect(rebuild?.rebuild == 1)
        #expect(Licensing.Build(version: "20261103")?.rebuild == 0)
        let fix = Licensing.Build(version: "20261102.20280501.2")
        #expect(fix?.features == ISO.`8601`.`1`.CalendarDate(extended: "2026-11-02"))
        #expect(fix?.release == ISO.`8601`.`1`.CalendarDate(extended: "2028-05-01"))
        #expect(fix?.rebuild == 2)
    }

    @Test func `a release on a day is a feature release that day`() throws {
        #expect(try Licensing.Build(released: Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)) == Licensing.Build(version: "20261030"))
    }

    @Test func `anything else is no build`() {
        for malformed in [
            "", "1.0", "2026110", "202611020", "20261332", "20260230", "2026-11-02", "2026110a", "２０２６１１０２",
            "20261102.", ".20261102", "20261102.20261101", "20261102.20270101.20280101", "20261102.0", "20261102.01",
            "20261102.12345678", "20261102.1.1", "20261102.20280501.0", "20261102.20280501.", "20261102.-1", "20261102.+1",
        ] as [Version.Opaque] {
            #expect(Licensing.Build(version: malformed) == nil, "\(malformed)")
        }
    }

    @Test func `builds sort by features, then by fix, as Sparkle sorts their versions`() {
        let builds = ["20270601", "20270110.20280501", "20270110", "20270601.20270701"].compactMap(Licensing.Build.init(version:))
        #expect(builds.sorted().map(\.release.extended) == ["2027-01-10", "2028-05-01", "2027-06-01", "2027-07-01"])
    }

    @Test func `a later build of the same day sorts after it and before the next day, as Sparkle sorts their versions`() {
        let versions: [Version.Opaque] = ["20270601", "20270110.20280501.1", "20270110.2", "20270110", "20270110.1", "20270110.20280501", "20270110.10"]
        let builds = versions.compactMap(Licensing.Build.init(version:))
        #expect(builds.count == versions.count)
        let sorted: [Version.Opaque] = ["20270110", "20270110.1", "20270110.2", "20270110.10", "20270110.20280501", "20270110.20280501.1", "20270601"]
        #expect(builds.sorted() == sorted.compactMap(Licensing.Build.init(version:)))
    }

    @Test func `a sold key keeps its license whatever its email looks like, and writes it back unchanged`() throws {
        let payload = #"{"edition":"standard","email":"not an address","issued":"2026-10-30","product":"p","purchase":"c","updatesUntil":"2027-10-30"}"#
        let license = try #require(Licensing.License(try IETF.RFC.`8259`.Decode.parse([Byte](utf8: payload))))
        #expect(license.email.written == "not an address")
        #expect(license.email.address == nil)
        let written: [Byte] = IETF.RFC.`8259`.Encode.encode(IETF.RFC.`8259`.Value(license), options: .init(sortKeys: true))
        #expect(String(decoding: written, as: UTF8.self) == payload)
    }
}
