#if Shop
    import Email
    import HTML
    import IETF_RFC_8032
    import ISO_8601_1
    import Licensing
    import Mail
    import Package
    import Testing
    import Time

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.resend Tests` {
        static let buyer = Licensing.Email("buyer@example.com")

        @Test func `resending emails the same license, once per ten minutes, and never says whether there was one`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let shop = counter.shop()
            try await shop.resend(Licensing.Email(" Buyer@Example.com "), from: "192.0.2.1")
            try await shop.resend(Self.buyer, from: "192.0.2.1")
            try await shop.resend(Licensing.Email("nobody@example.com"), from: "192.0.2.1")
            #expect(counter.sent.count == 1)
            let letter = try #require(counter.sent.first)
            #expect(letter.plain.hasPrefix("Here is your license again."))
            #expect(!letter.plain.contains("Thank you"))
            let license = try Licensing.Key(try #require(letter.keys.first)).license(verifiedWith: Counter.sandbox.publicKey, product: "finch")
            #expect(license.purchase == "cs_test_1")
            #expect(license.issued.extended == "2026-10-30")
        }

        @Test func `resending two products emails one letter that names both, with a key for each`() async throws {
            let wren = Licensing.Shop.Product(id: "wren", name: "Wren", offers: ["link_wren"])
            let counter = Counter([.of("cs_test_1", offer: "link_wren"), .of("cs_test_2")])
            try await counter.shop(others: [wren]).resend(Self.buyer, from: "192.0.2.1")
            let letter = try #require(counter.sent.first)
            #expect(letter.subject == "Your licenses: Finch, Wren")
            #expect(letter.keys.count == 2)
        }

        @Test func `a resend that fails to send can be tried again after a minute`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let shop = counter.shop()
            counter.failing = ["buyer@example.com"]
            await #expect(throws: Licensing.Shop.Failure.mail(.unavailable)) { try await shop.resend(Self.buyer, from: "192.0.2.1") }
            counter.failing = []
            try await shop.resend(Self.buyer, from: "192.0.2.1")
            #expect(counter.sent.isEmpty)
            counter.advance(61)
            try await shop.resend(Self.buyer, from: "192.0.2.1")
            #expect(counter.sent.count == 1)
        }

        @Test func `a resend finds the purchases of both modes, and none that was refunded or is not known to stand`() async throws {
            let counter = Counter([.of("cs_test_1"), .of("cs_live_1"), .of("cs_live_2", refunded: true), .of("cs_live_3", refunded: nil)])
            try await counter.shop().resend(Self.buyer, from: "192.0.2.1")
            let keys = try #require(counter.sent.first).keys
            #expect(keys.count == 2)
            #expect(try Licensing.Key(keys[0]).license(verifiedWith: Counter.live.publicKey, product: "finch").purchase == "cs_live_1")
            #expect(try Licensing.Key(keys[1]).license(verifiedWith: Counter.sandbox.publicKey, product: "finch").purchase == "cs_test_1")
        }

        @Test func `a resend of an older purchase carries the key but no thanks page link`() async throws {
            let counter = Counter([.of("cs_test_old", created: Counter.opened - .seconds(2 * 86_400))])
            try await counter.shop().resend(Self.buyer, from: "192.0.2.1")
            let letter = try #require(counter.sent.first)
            #expect(!letter.plain.contains("session_id"))
            #expect(!letter.html.contains("session_id"))
            #expect(letter.keys.count == 1)
        }

        @Test func `all addresses together get at most 60 resends an hour`() async throws {
            let counter = Counter((0..<61).map { .of("cs_test_\($0)", "b\($0)@example.com") })
            let shop = counter.shop()
            for index in 0..<61 { try await shop.resend(Licensing.Email("b\(index)@example.com"), from: "10.0.0.\(index)") }
            #expect(counter.sent.count == 60)
        }

        @Test func `one caller cannot use up everyone's resends`() async throws {
            let counter = Counter((0..<61).map { .of("cs_test_\($0)", "b\($0)@example.com") })
            let shop = counter.shop()
            for index in 0..<60 { try await shop.resend(Licensing.Email("b\(index)@example.com"), from: "198.51.100.7") }
            #expect(counter.sent.count == 5)
            try await shop.resend(Licensing.Email("b60@example.com"), from: "203.0.113.9")
            #expect(counter.sent.count == 6)
        }

        @Test func `addresses that never bought do not use up the hour's resends`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let shop = counter.shop()
            for index in 0..<100 { try await shop.resend(Licensing.Email("nobody\(index)@example.com"), from: "10.0.\(index / 5).\(index)") }
            try await shop.resend(Self.buyer, from: "203.0.113.9")
            #expect(counter.sent.count == 1)
        }

        @Test func `a buyer's address is mailed at most three times a day`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let shop = counter.shop()
            for index in 0..<6 {
                try await shop.resend(Self.buyer, from: "10.0.0.\(index)")
                counter.advance(601)
            }
            #expect(counter.sent.count == 3)
            counter.now = Counter.opened + .seconds(86_401)
            try await shop.resend(Self.buyer, from: "10.0.1.1")
            #expect(counter.sent.count == 4)
        }

        @Test func `an address is mailed up to the 254 characters an address may have, and a longer one is not looked up`() async throws {
            func address(_ last: Int) -> String {
                [String(repeating: "a", count: 64) + "@" + String(repeating: "b", count: 63), String(repeating: "c", count: 63), String(repeating: "d", count: last)].joined(separator: ".")
            }
            let (longest, over) = (address(61), address(62))
            #expect(longest.count == 254)
            let counter = Counter([.of("cs_live_1", longest), .of("cs_live_2", over)])
            let shop = counter.shop()
            try await shop.resend(Licensing.Email(longest), from: "192.0.2.1")
            try await shop.resend(Licensing.Email(over), from: "192.0.2.1")
            #expect(counter.sent.map { $0.to.map(\.address) } == [[longest]])
        }

        @Test func `a resend that fails at the first moment a clock can show is tried again a minute later`() async throws {
            let counter = Counter([.of("cs_test_1", created: Time.Instant(secondsSinceUnixEpoch: 0))])
            counter.now = Time.Instant(secondsSinceUnixEpoch: .min)
            let shop = counter.shop()
            counter.failing = ["buyer@example.com"]
            await #expect(throws: Licensing.Shop.Failure.mail(.unavailable)) { try await shop.resend(Self.buyer, from: "192.0.2.1") }
            counter.failing = []
            counter.advance(59)
            try await shop.resend(Self.buyer, from: "192.0.2.1")
            #expect(counter.sent.isEmpty)
            counter.advance(1)
            try await shop.resend(Self.buyer, from: "192.0.2.1")
            #expect(counter.sent.count == 1)
        }

        @Test func `a resend asks only the accounts there are, and fails when one does not answer`() async throws {
            let counter = Counter([.of("cs_test_1"), .of("cs_live_1")])
            try await counter.shop(modes: [.live]).resend(Self.buyer, from: "192.0.2.1")
            #expect(try #require(counter.sent.first).keys.count == 1)
            counter.down = true
            await #expect(throws: Licensing.Shop.Failure.provider(.unavailable(503))) { try await counter.shop().resend(Self.buyer, from: "192.0.2.1") }
            #expect(counter.sent.count == 1)
        }
    }
#endif
