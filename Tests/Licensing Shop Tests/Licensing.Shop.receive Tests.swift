#if Shop
    import Email
    import IETF_RFC_8032
    import ISO_8601_1
    import Licensing
    import Mail
    import Package
    import Testing
    import Time
    import Version

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.receive Tests` {
        @Test func `a paid checkout emails a license that verifies`() async throws {
            let counter = Counter([.of("cs_test_1")])
            #expect(try await counter.shop().deliver("bought cs_test_1", signed: "test") == .sent)
            let letter = try #require(counter.sent.first)
            #expect(letter.to.map(\.address) == ["buyer@example.com"])
            #expect(letter.from.address == "licenses@example.com")
            #expect(letter.subject == "Your Finch license")
            #expect(letter.replyTo?.address == "help@example.com")
            #expect(letter.bcc == nil)
            #expect(letter.plain.contains("write to help@example.com"))
            #expect(letter.plain.hasSuffix("\n\nSeller · No. 1"))
            #expect(letter.plain.hasPrefix("Thank you for your purchase."))
            #expect(letter.plain.contains("Finch, bought 2026-10-30, updates until 2027-10-30:"))
            #expect(letter.plain.contains("Download Finch: https://example.com/finch/"))
            #expect(letter.plain.contains("https://example.com/licenses/thanks?session_id=cs_test_1"))
            #expect(letter.plain.contains("Have it sent again at https://example.com/licenses/resend."))
            let key = try #require(letter.keys.first)
            let build = try #require(Licensing.Build(version: "20271030"))
            let license = try Licensing.Key(key).license(verifiedWith: Counter.sandbox.publicKey, product: "finch", build: build)
            #expect(license.until.extended == "2027-10-30")
            #expect(license.purchase == "cs_test_1")
        }

        @Test func `a paid purchase whose email does not parse still gets its license, to that email as written`() async throws {
            let purchase = Licensing.Shop.Purchase.of("cs_live_1", "not an address")
            let counter = Counter([purchase])
            let license = try #require(counter.shop().license(for: purchase))
            #expect(license.email.written == "not an address")
            #expect(license.email.address == nil)
            #expect(counter.log == ["a paid purchase's email address does not parse: license issued to it as written"])
            await #expect(throws: Licensing.Shop.Failure.mail(.unsupported(.to))) { try await counter.shop().deliver("bought cs_live_1", signed: "live") }
        }

        @Test func `a delivery no account signed is refused and sends nothing`() async throws {
            let counter = Counter([.of("cs_test_1")])
            #expect(try await counter.shop().deliver("bought cs_test_1", signed: "other") == .refused)
            #expect(try await counter.shop().deliver("returned cs_test_1", signed: nil) == .refused)
            #expect(counter.sent.isEmpty)
        }

        @Test func `a signed delivery that does not read is a failure`() async throws {
            await #expect(throws: Licensing.Shop.Failure.provider(.malformed)) { try await Counter().shop().deliver("bought", signed: "test") }
        }

        @Test func `unpaid, other products and other events owe nothing`() async throws {
            let counter = Counter([.of("cs_test_1", payment: .waiting), .of("cs_test_2", offer: "link_other"), .of("cs_test_3", refunded: true)])
            for body in ["bought cs_test_1", "bought cs_test_2", "bought cs_test_3", "invoiced cs_test_1"] {
                #expect(try await counter.shop().deliver(body, signed: "test") == .ignored)
            }
            #expect(counter.sent.isEmpty)
        }

        @Test func `a live purchase is signed with the live key, a sandbox purchase with the sandbox key`() async throws {
            for (id, signature, signer, other) in [
                ("cs_live_1", "live", Counter.live, Counter.sandbox), ("cs_test_1", "test", Counter.sandbox, Counter.live),
            ] {
                let counter = Counter([.of(id)])
                #expect(try await counter.shop().deliver("bought \(id)", signed: signature) == .sent)
                let key = try Licensing.Key(try #require(counter.sent.first?.keys.first))
                #expect(throws: Never.self) { try key.license(verifiedWith: signer.publicKey, product: "finch") }
                #expect(throws: Licensing.Failure.forged) { try key.license(verifiedWith: other.publicKey, product: "finch") }
            }
        }

        @Test func `an event that one account signs cannot claim the other mode`() async throws {
            let counter = Counter([.of("cs_live_1"), .of("cs_test_1")])
            #expect(try await counter.shop().deliver("bought cs_live_1", signed: "test") == .refused)
            #expect(try await counter.shop().deliver("bought cs_test_1", signed: "live") == .refused)
            #expect(try await counter.shop(modes: [.test]).deliver("bought cs_live_1", signed: "live") == .refused)
            #expect(counter.sent.isEmpty)
        }

        @Test func `a redelivery is emailed once, also when the mark could not be written`() async throws {
            for unmarkable in [false, true] {
                let counter = Counter([.of("cs_test_1")])
                counter.unmarkable = unmarkable
                let shop = counter.shop()
                #expect(try await shop.deliver("bought cs_test_1", signed: "test") == .sent)
                #expect(try await shop.deliver("bought cs_test_1", signed: "test") == .duplicate)
                #expect(counter.sent.count == 1)
                #expect(counter.log.isEmpty == !unmarkable)
            }
        }

        @Test func `a purchase is not emailed again after the server restarts`() async throws {
            let counter = Counter([.of("cs_test_1")])
            #expect(try await counter.shop().deliver("bought cs_test_1", signed: "test") == .sent)
            #expect(counter.marked == ["cs_test_1"])
            #expect(try await counter.shop().deliver("bought cs_test_1", signed: "test") == .duplicate)
            #expect(counter.sent.count == 1)
        }

        @Test func `a letter that does not go out is sent at the next delivery`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let shop = counter.shop()
            counter.failing = ["buyer@example.com"]
            await #expect(throws: Licensing.Shop.Failure.mail(.unavailable)) { try await shop.deliver("bought cs_test_1", signed: "test") }
            counter.failing = []
            #expect(try await shop.deliver("bought cs_test_1", signed: "test") == .sent)
        }

        @Test func `a sandbox purchase is emailed only to an allowed address; a live one to anyone`() async throws {
            let testers = Licensing.Shop.Testers(["@example.com", "Me@Example.org"])
            for allowed in ["finch@example.com", "FINCH@EXAMPLE.COM", "me@example.org"] {
                #expect(testers.admits(.of("cs_test_1", allowed)))
            }
            for refused in ["x@evilexample.com", "x@example.com.evil", "a@b@example.com", "example.com", "@example.com", "other@example.org"] {
                #expect(!testers.admits(.of("cs_test_1", refused)))
            }
            #expect(!testers.admits(.of("cs_test_1", nil)))
            #expect(testers.admits(.of("cs_live_1", "buyer@example.net")))
            let counter = Counter([.of("cs_test_1", "buyer@example.net")])
            #expect(try await counter.shop().deliver("bought cs_test_1", signed: "test") == .ignored)
            #expect(counter.sent.isEmpty)
        }

        @Test func `a failure is named by service and status, never by what it carries`() {
            #expect("\(Licensing.Shop.Failure.provider(.unavailable(403)))" == "the payment provider answered 403")
            #expect("\(Licensing.Shop.Failure.provider(.unavailable(0)))" == "the payment provider did not answer")
            #expect("\(Licensing.Shop.Failure.provider(.forged))" == "the payment provider did not sign this")
            #expect("\(Licensing.Shop.Failure.mail(.refused(reason: "no buyer@example.com")))" == "the mail service refused the letter")
        }

        @Test func `a purchase made outside the years of four digits gives no license, and the log says so`() {
            let counter = Counter()
            #expect(counter.shop().license(for: .of("cs_live_1", created: Time.Instant(secondsSinceUnixEpoch: .max))) == nil)
            #expect(counter.log == ["a paid purchase was made at a time without a four-digit year: no license issued"])
        }

        @Test func `a purchase is not emailed while its account does not say whether it was, and is at the next delivery`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let shop = counter.shop()
            counter.down = true
            await #expect(throws: Licensing.Shop.Failure.provider(.unavailable(503))) { try await shop.deliver("bought cs_test_1", signed: "test") }
            #expect(counter.sent.isEmpty)
            counter.down = false
            #expect(try await shop.deliver("bought cs_test_1", signed: "test") == .sent)
        }
    }
#endif
