#if Shop
    import Cardinal
    import Email
    import IETF_RFC_8032
    import Licensing
    import Package
    import Testing

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.Reissued Tests` {
        static let fresh = signer(3)

        static func counter() -> Counter {
            Counter([
                .of("cs_live_a", "one@example.org"),
                .of("cs_live_b", "One@Example.org"),
                .of("cs_live_c", "two@example.org"),
                .of("cs_live_refunded", "three@example.org", refunded: true),
                .of("cs_live_other", "four@example.org", offer: "link_other"),
                .of("cs_test_x", "five@example.org"),
                .of("cs_test_y", "tester@example.com"),
            ])
        }

        @Test func `every live buyer gets one email with all their licenses, signed with the new key only`() async throws {
            let counter = Self.counter()
            #expect(try await counter.shop(live: Self.fresh).reissue(.live, letters: .sent) == .init(addresses: 2, licenses: 3))
            #expect(counter.sent.map { $0.to[0].address.lowercased() } == ["one@example.org", "two@example.org"])
            let one = try #require(counter.sent.first)
            #expect(one.plain.hasPrefix("Your licenses have new keys."))
            let purchases = try one.keys.map { try Licensing.Key($0).license(verifiedWith: Self.fresh.publicKey, product: "finch").purchase }
            #expect(Set(purchases) == ["cs_live_a", "cs_live_b"])
            for key in one.keys {
                #expect(throws: Licensing.Failure.forged) { try Licensing.Key(key).license(verifiedWith: Counter.live.publicKey, product: "finch") }
            }
        }

        @Test func `a dry run counts and sends nothing, and an account that is not served has no count`() async throws {
            let counter = Self.counter()
            #expect(try await counter.shop().reissue(.live, letters: .counted) == .init(addresses: 2, licenses: 3))
            #expect(try await counter.shop(modes: [.test]).reissue(.live, letters: .sent) == nil)
            #expect(counter.sent.isEmpty)
        }

        @Test func `the sandbox rehearsal mails only the sandbox recipients, signed with the sandbox key`() async throws {
            let counter = Self.counter()
            #expect(try await counter.shop().reissue(.test, letters: .sent) == .init(addresses: 1, licenses: 1))
            let letter = try #require(counter.sent.first)
            #expect(letter.to.map(\.address) == ["tester@example.com"])
            #expect(letter.plain.hasPrefix("Your license has a new key."))
            let key = try Licensing.Key(try #require(letter.keys.first))
            #expect(throws: Never.self) { try key.license(verifiedWith: Counter.sandbox.publicKey, product: "finch") }
        }

        @Test func `an email that does not go out is named, and the others still go`() async throws {
            let counter = Self.counter()
            counter.failing = ["two@example.org"]
            #expect(try await counter.shop().reissue(.live, letters: .sent)?.unsent == ["two@example.org"])
            #expect(counter.sent.count == 1)
        }

        @Test func `a provider that does not answer stops the reissue, and a license that cannot be opened is not counted`() async throws {
            let counter = Counter([.of("cs_live_a", "one@example.org"), .of("cs_live_b", "two@example.org", offer: "link_ninth")])
            #expect(try await counter.shop(others: [Counter.ninth]).reissue(.live, letters: .counted) == .init(addresses: 1, licenses: 1))
            counter.down = true
            await #expect(throws: Licensing.Shop.Failure.provider(.unavailable(503))) { try await counter.shop().reissue(.live, letters: .sent) }
            #expect(counter.sent.isEmpty)
        }
    }
#endif
