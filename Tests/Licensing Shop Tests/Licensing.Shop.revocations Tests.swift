#if Shop
    import IETF_RFC_8032
    import Licensing
    import Testing

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.revocations Tests` {
        @Test func `the list names the refunded purchases of both accounts, signed with the live key`() async throws {
            let counter = Counter()
            counter.refunded = ["cs_live_r", "cs_test_r"]
            let text = try await counter.shop().revocations()
            let list = try Licensing.Revocations(text, verifiedWith: [Counter.live.publicKey])
            #expect(list.purchases == ["cs_live_r", "cs_test_r"])
            #expect(list.issued == Counter.opened)
            #expect(throws: Licensing.Failure.forged) { try Licensing.Revocations(text, verifiedWith: [Counter.sandbox.publicKey]) }
        }

        @Test func `the accounts are read at most once an hour, and again after a refund arrives`() async throws {
            let counter = Counter()
            let shop = counter.shop(modes: [.live])
            let first = try await shop.revocations()
            #expect(try await shop.revocations() == first)
            #expect(counter.reads == 1)
            counter.refunded = ["cs_live_r"]
            #expect(try await shop.deliver("returned cs_live_r", signed: "live") == .revoked)
            let text = try await shop.revocations()
            #expect(counter.reads == 2)
            #expect(try Licensing.Revocations(text, verifiedWith: [Counter.live.publicKey]).purchases == ["cs_live_r"])
            counter.advance(3_600)
            _ = try await shop.revocations()
            #expect(counter.reads == 3)
        }

        @Test func `there is no list while an account does not answer`() async {
            let counter = Counter()
            counter.down = true
            await #expect(throws: Licensing.Shop.Failure.provider(.unavailable(503))) { try await counter.shop().revocations() }
        }
    }
#endif
