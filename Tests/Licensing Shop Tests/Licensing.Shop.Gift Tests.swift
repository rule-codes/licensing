#if Shop
    import Email
    import HTML
    import IETF_RFC_8032
    import ISO_8601_1
    import Licensing
    import Mail
    import Package
    import Testing

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.Gift Tests` {
        @Test func `a given license is the purchase's email, reading "Here is your license", signed with the live key`() async throws {
            let counter = Counter()
            let gift = try await counter.shop().give("finch", to: Licensing.Email(" press@example.org "))
            let letter = try #require(counter.sent.first)
            #expect(letter.to.map(\.address) == ["press@example.org"])
            #expect(letter.bcc?.map(\.address) == ["help@example.com"])
            #expect(letter.subject == "Your Finch license")
            #expect(letter.plain.hasPrefix("Here is your license."))
            #expect(!letter.plain.contains("refund"))
            #expect(!letter.plain.contains("thanks?session_id"))
            #expect(letter.plain.contains("Finch, given 2026-10-30, updates until 2027-10-30:"))
            #expect(letter.html.contains("Given"))
            let license = try Licensing.Key(try #require(letter.keys.first)).license(verifiedWith: Counter.live.publicKey, product: "finch")
            #expect(license.purchase == gift.purchase)
            #expect(license.email.written == "press@example.org")
            #expect(license.until.extended == "2027-10-30")
            #expect("\(gift)" == "gave a finch license, purchase \(gift.purchase), to press@example.org, copied to the support address")
        }

        @Test func `an unknown product, a missing address or a letter that does not go out is refused`() async {
            let counter = Counter()
            let shop = counter.shop()
            counter.failing = ["down@example.org"]
            await #expect(throws: Licensing.Shop.Gift.Refusal.product("other")) { try await shop.give("other", to: Licensing.Email("press@example.org")) }
            await #expect(throws: Licensing.Shop.Gift.Refusal.address("")) { try await shop.give("finch", to: Licensing.Email("")) }
            await #expect(throws: Licensing.Shop.Gift.Refusal.address("not an address")) { try await shop.give("finch", to: Licensing.Email("not an address")) }
            await #expect(throws: Licensing.Shop.Gift.Refusal.unsent(.mail(.unavailable))) { try await shop.give("finch", to: Licensing.Email("down@example.org")) }
            #expect(counter.sent.isEmpty)
        }

        @Test func `a given license's purchase never collides with another gift`() {
            let ids = (0..<100).map { _ in Licensing.Shop.Gift.number() }
            #expect(Set(ids).count == 100)
            #expect(ids.allSatisfy { $0.hasPrefix("given_") && $0.count == 38 })
        }

        @Test func `a license given after the years of four digits is refused, and nothing is sent`() async {
            let counter = Counter()
            counter.advance(253_402_300_800)
            await #expect(throws: Licensing.Shop.Gift.Refusal.unsigned) { try await counter.shop().give("finch", to: Licensing.Email("press@example.org")) }
            #expect(counter.sent.isEmpty)
        }

        @Test func `a product whose name cannot start a link to its app gets no license by gift`() async {
            let counter = Counter()
            await #expect(throws: Licensing.Shop.Gift.Refusal.unsigned) { try await counter.shop(others: [Counter.ninth]).give("9finch", to: Licensing.Email("press@example.org")) }
            #expect(counter.sent.isEmpty)
        }
    }
#endif
