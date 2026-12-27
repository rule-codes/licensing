#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_3986
    import IETF_RFC_8032
    import Licensing
    import Testing
    import Time
    import Version

    extension Allocations {
        static func configuration() throws -> Licensing.Configuration {
            func key(_ byte: UInt8) throws -> IETF.RFC.`8032`.Ed25519.PublicKey {
                try IETF.RFC.`8032`.Ed25519.PrivateKey(rawRepresentation: [UInt8](repeating: byte, count: 32)).publicKey
            }
            let page = try IETF.RFC.`3986`.URI("https://example.com/buy")
            return try Licensing.Configuration(
                product: "ledger",
                live: key(1),
                sandbox: key(2),
                .release,
                build: #require(Licensing.Build(version: "20261101")),
                trial: .seconds(14 * 86_400),
                purchase: page,
                resend: page,
                support: page
            )
        }

        @Test func `Licensing.Status.init(_:key:trialStart:now:revocations:)`() throws {
            let configuration = try Self.configuration()
            let start = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
            Self.record("Licensing.Status.init(_:key:trialStart:now:revocations:)", expected: 0) {
                Benchmark.consume(Licensing.Status(configuration, key: nil, trialStart: start, now: start))
            }
        }

        @Test func `Licensing.Status.init(_:key:used:revocations:)`() throws {
            let configuration = try Self.configuration()
            Self.record("Licensing.Status.init(_:key:used:revocations:)", expected: 0) {
                Benchmark.consume(Licensing.Status(configuration, key: nil, used: 3))
            }
        }
    }
#endif
