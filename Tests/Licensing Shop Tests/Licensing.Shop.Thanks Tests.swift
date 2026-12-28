#if Shop
    import IETF_RFC_3986
    import IETF_RFC_8032
    import Licensing
    import Package
    import Testing
    import Time

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.Thanks Tests` {
        @Test func `the thanks page shows the key it paid for, with a link that unlocks the app`() async throws {
            let unlock = try #require(try await Counter([.of("cs_test_a1")]).shop().thanks("cs_test_a1", from: "192.0.2.1").unlock)
            #expect(unlock.name == "Finch")
            #expect(try Licensing.Key(unlock.key).license(verifiedWith: Counter.sandbox.publicKey, product: "finch").purchase == "cs_test_a1")
            #expect("\(unlock.link)" == "finch-dev://activate?key=\(unlock.key)")
        }

        @Test func `a live purchase unlocks the release app, a sandbox purchase only the debug build`() async throws {
            let shop = Counter([.of("cs_live_a1"), .of("cs_test_a1")]).shop()
            #expect(try #require(try await shop.thanks("cs_live_a1", from: "192.0.2.1").unlock).link.scheme?.value == "finch")
            #expect(try #require(try await shop.thanks("cs_test_a1", from: "192.0.2.2").unlock).link.scheme?.value == "finch-dev")
        }

        @Test func `only the account that an id names is asked`() async throws {
            let counter = Counter([.of("cs_live_a1")])
            #expect(try await counter.shop(modes: [.test]).thanks("cs_live_a1", from: "192.0.2.1") == .unknown)
            #expect(counter.lookups.isEmpty)
            #expect(try await counter.shop().thanks("cs_live_a1", from: "192.0.2.1").unlock != nil)
        }

        @Test func `the thanks page says why it unlocks nothing: not paid yet, refunded, or no such purchase`() async throws {
            let counter = Counter([
                .of("cs_test_unpaid", payment: .waiting),
                .of("cs_test_open", nil, payment: .waiting, refunded: nil),
                .of("cs_test_expired", nil, payment: .lapsed, refunded: nil),
                .of("cs_test_refunded", refunded: true),
            ])
            let shop = counter.shop()
            #expect(try await shop.thanks("cs_test_unpaid", from: "192.0.2.1") == .pending)
            #expect(try await shop.thanks("cs_test_open", from: "192.0.2.1") == .pending)
            #expect(try await shop.thanks("cs_test_expired", from: "192.0.2.1") == .unknown)
            #expect(try await shop.thanks("cs_test_refunded", from: "192.0.2.1") == .refunded)
            for id in ["cs_test_unknown", "pi_123", "cs_test_a/../b", "", "cs_test_" + String(repeating: "x", count: 300)] {
                #expect(try await shop.thanks(id, from: "192.0.2.1") == .unknown)
            }
            #expect(counter.lookups == ["cs_test_unpaid", "cs_test_open", "cs_test_expired", "cs_test_refunded", "cs_test_unknown"])
        }

        @Test func `one caller looks up at most 30 purchases an hour`() async throws {
            let counter = Counter()
            let shop = counter.shop()
            for index in 0..<40 { _ = try await shop.thanks("cs_test_\(index)", from: "198.51.100.7") }
            #expect(counter.lookups.count == 30)
            _ = try await shop.thanks("cs_test_other", from: "203.0.113.9")
            #expect(counter.lookups.count == 31)
        }

        @Test func `the thanks page shows the key only for a day; after that the id is no password for it`() async throws {
            let counter = Counter([.of("cs_test_a1")])
            let shop = counter.shop()
            counter.advance(86_399)
            #expect(try await shop.thanks("cs_test_a1", from: "192.0.2.1").unlock != nil)
            counter.advance(2)
            #expect(try await shop.thanks("cs_test_a1", from: "192.0.2.1") == .mailed)
        }

        @Test func `an id of 200 characters is looked up, a longer one is not`() async throws {
            let longest = "cs_test_" + String(repeating: "x", count: 192)
            let counter = Counter([.of(longest)])
            let shop = counter.shop()
            #expect(try await shop.thanks(longest, from: "192.0.2.1").unlock != nil)
            #expect(try await shop.thanks(longest + "x", from: "192.0.2.1") == .unknown)
            #expect(counter.lookups == [longest])
        }

        @Test func `a purchase whose license cannot be shown is told so, or pointed to its email`() async throws {
            let counter = Counter([.of("cs_test_other", offer: "link_other"), .of("cs_test_ninth", offer: "link_ninth")])
            let shop = counter.shop(others: [Counter.ninth])
            #expect(try await shop.thanks("cs_test_other", from: "192.0.2.1") == .unknown)
            #expect(try await shop.thanks("cs_test_ninth", from: "192.0.2.1") == .mailed)
            counter.down = true
            await #expect(throws: Licensing.Shop.Failure.provider(.unavailable(503))) { try await shop.thanks("cs_test_other", from: "192.0.2.1") }
        }

        @Test func `a license unlocks only with the key of its mode, and names a product no longer sold by its id`() throws {
            let license = try Licensing.License(product: "wren", email: Licensing.Email("buyer@example.com"), purchase: "cs_test_1", at: Counter.opened)
            #expect(Licensing.Shop.Unlock(license, mode: .test, in: Counter().shop(test: nil)) == nil)
            #expect(try #require(Licensing.Shop.Unlock(license, mode: .test, in: Counter().shop())).name == "wren")
        }
    }
#endif
