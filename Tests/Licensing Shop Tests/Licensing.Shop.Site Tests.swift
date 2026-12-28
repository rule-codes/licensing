#if Shop
    import Byte
    import Email
    import HTML
    import HTTP
    import IETF_RFC_3986
    import IETF_RFC_8032
    import IETF_RFC_9110
    import Licensing
    import Package
    import Testing

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.Site Tests` {
        static func site(_ shop: Licensing.Shop?, upgrade: String? = nil) throws -> Licensing.Shop.Site {
            Licensing.Shop.Site(
                catalogue: Counter.catalogue(upgrade: upgrade),
                shop: shop,
                frame: .init(stylesheet: "/style.css", links: [.init("Terms", "/terms/"), .init("Security", "/security/")], imprint: "Seller · Main Street 1"),
                hook: .init(path: try IETF.RFC.`3986`.URI.Path("/licenses/provider/webhook"), signature: .init(unchecked: "Provider-Signature")),
                caller: .init(unchecked: "X-Forwarded-For")
            )
        }

        static func request(
            _ method: IETF.RFC.`9110`.Method,
            _ target: String,
            headers: [(String, String)] = [],
            body: String = ""
        ) throws -> IETF.RFC.`9110`.Message.Request<[Byte]> {
            let parts = target.split(separator: "?", maxSplits: 1)
            return IETF.RFC.`9110`.Message.Request(
                method: method,
                target: .origin(
                    path: try IETF.RFC.`3986`.URI.Path(String(parts[0])),
                    query: parts.count > 1 ? try IETF.RFC.`3986`.URI.Query(parts[1]) : nil
                ),
                headers: .init(headers.map { .init(name: .init(unchecked: $0.0), value: .init(unchecked: $0.1)) }),
                content: body.isEmpty ? nil : [Byte](utf8: body)
            )
        }

        static func text(_ response: IETF.RFC.`9110`.Message.Response<[Byte]>?) -> String {
            String(decoding: (response?.content ?? []).map(\.bitPattern), as: UTF8.self)
        }

        @Test func `an unconfigured shop says so, and serves only the pages that need no key`() async throws {
            let site = try Self.site(nil)
            let health = await site.answer(try Self.request(.get, "/licenses/health"))
            #expect(health?.status == .serviceUnavailable)
            #expect(Self.text(health) == "not configured\n")
            for (method, path) in [(.post, "/licenses/provider/webhook"), (.post, "/licenses/resend"), (.get, "/licenses/revoked")] as [(IETF.RFC.`9110`.Method, String)] {
                #expect(await site.answer(try Self.request(method, path, body: "x"))?.status == .serviceUnavailable)
            }
            #expect(await site.answer(try Self.request(.get, "/licenses/nothing")) == nil)
            #expect(await site.answer(try Self.request(.post, "/licenses/health")) == nil)
            let page = await site.answer(try Self.request(.get, "/licenses/upgrade?product=finch"))
            #expect(page?.status == .ok)
            #expect(Self.text(page).contains("The version of Finch you have"))
            #expect(page?.headers[.init(unchecked: "Content-Security-Policy")].first?.text.contains("form-action 'self'") == true)
        }

        @Test func `the webhook answers ok for what it signed for, and 400 for a bad signature`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let site = try Self.site(counter.shop())
            let good = await site.answer(
                try Self.request(.post, "/licenses/provider/webhook", headers: [("Provider-Signature", "test")], body: "bought cs_test_1")
            )
            #expect(good?.status == .ok)
            #expect(counter.sent.count == 1)
            let bad = await site.answer(try Self.request(.post, "/licenses/provider/webhook", body: "bought cs_test_1"))
            #expect(bad?.status == .badRequest)
            #expect(Self.text(bad) == "bad signature\n")
            let broken = await site.answer(try Self.request(.post, "/licenses/provider/webhook", headers: [("Provider-Signature", "test")], body: "bought"))
            #expect(broken?.status == .internalServerError)
            #expect(counter.log.last?.hasPrefix("webhook failed: ") == true)
            #expect(Self.text(await site.answer(try Self.request(.get, "/licenses/health"))) == "ok\n")
        }

        @Test func `the resend form mails the address it was given, and answers the same for any address`() async throws {
            let counter = Counter([.of("cs_test_1", "buyer+a@example.com")])
            let site = try Self.site(counter.shop())
            let known = site.resend(try Self.request(.post, "/licenses/resend", body: "email=buyer%2Ba%40example.com&empty=&broken"))
            await known.sending?.value
            #expect(counter.sent.first?.to.map(\.address) == ["buyer+a@example.com"])
            let unknown = site.resend(try Self.request(.post, "/licenses/resend", body: "email=nobody@example.com"))
            await unknown.sending?.value
            #expect(counter.sent.count == 1)
            #expect(known.response == unknown.response)
            let long = site.resend(try Self.request(.post, "/licenses/resend", body: String(repeating: "a", count: 16 << 10 + 1)))
            #expect(long.response.status == .contentTooLarge)
            #expect(Self.text(await site.answer(try Self.request(.get, "/licenses/resend"))).contains("action=\"/licenses/resend\""))
        }

        @Test func `the resend form takes what fits in 16 KiB, and nothing longer`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let site = try Self.site(counter.shop())
            let filled = "email=buyer@example.com&padding="
            let longest = filled + String(repeating: "a", count: 16_384 - filled.utf8.count)
            let taken = site.resend(try Self.request(.post, "/licenses/resend", body: longest))
            await taken.sending?.value
            #expect(taken.response.status == .ok)
            #expect(counter.sent.count == 1)
            #expect(site.resend(try Self.request(.post, "/licenses/resend", body: longest + "a")).response.status == .contentTooLarge)
        }

        @Test func `the resend page asks for the address the buyer used, in a field the browser checks`() throws {
            let page = try String(Self.site(nil).resend)
            #expect(page.contains("Enter the email address you bought with."))
            let field = try #require(page.split(separator: "<input").dropFirst().first?.split(separator: ">").first)
            for attribute in ["type=\"email\"", "name=\"email\"", "required", "autocomplete=\"email\""] { #expect(field.contains(attribute)) }
            #expect(page.contains(">Send</button>"))
        }

        @Test func `the links at the foot of a page stand apart by a dot, with none before the first`() throws {
            let foot = try #require(String(Self.site(nil).sent).split(separator: "<footer").last)
            let texts = foot.split(separator: "<").compactMap { $0.split(separator: ">", maxSplits: 1).dropFirst().first?.trimmingPrefix(while: \.isWhitespace) }
                .map { String($0.reversed().trimmingPrefix(while: \.isWhitespace).reversed()) }
                .filter { !$0.isEmpty }
            #expect(texts == ["Terms", "·", "Security", "Seller · Main Street 1 ·", "help@example.com"])
        }

        @Test func `the thanks address shows the key, and the revoked list is cached for an hour`() async throws {
            let site = try Self.site(Counter([.of("cs_test_1")]).shop())
            let page = Self.text(await site.answer(try Self.request(.get, "/licenses/thanks?session_id=cs_test_1")))
            #expect(page.contains(">Unlock Finch</a>"))
            #expect(page.contains("Download Finch"))
            #expect(page.contains("This opens Finch and activates your license."))
            #expect(page.contains("Your license key, also in your email:"))
            let license = try Licensing.License(product: "finch", email: Licensing.Email("buyer@example.com"), purchase: "cs_test_1", at: Counter.opened)
            #expect(page.contains("<pre class=\"key\">\(Licensing.Key(signing: license, with: Counter.sandbox))</pre>"))
            #expect(page.contains("Or open the app's License window and paste the key."))
            #expect(page.contains("<title>Thank you · Seller</title>"))
            #expect(page.contains("Seller · Main Street 1"))
            let list = await site.answer(try Self.request(.get, "/licenses/revoked"))
            #expect(list?.headers[.cacheControl].first?.text == "public, max-age=3600")
            #expect(throws: Never.self) { try Licensing.Revocations(Self.text(list), verifiedWith: [Counter.live.publicKey]) }
        }

        @Test func `the caller is the last address the router saw`() throws {
            let site = try Self.site(nil)
            #expect(site.asker(try Self.request(.get, "/", headers: [("X-Forwarded-For", "198.51.100.1, 203.0.113.7")])) == "203.0.113.7")
            #expect(site.asker(try Self.request(.get, "/")).isEmpty)
        }

        @Test func `a refunded buyer is told no license comes, with the support address, never that it is on its way`() throws {
            let page = try Self.site(nil).thanks(.refunded)
            let body = try String(page)
            #expect(page.title == "Refunded")
            #expect(body.contains("refunded"))
            #expect(body.contains("Questions about the refund? Write to"))
            #expect(body.contains("mailto:help@example.com"))
            #expect(!body.contains("on its way"))
            #expect(!body.contains("resend"))
        }

        @Test func `a payment not through yet is told the license follows when it is`() throws {
            let body = try String(Self.site(nil).thanks(.pending))
            #expect(body.contains("has not come through yet"))
            #expect(!body.contains("paste the key"))
        }

        @Test func `a paid buyer is pointed to the email, and an unknown purchase is not promised a license`() throws {
            #expect(try String(Self.site(nil).thanks(.mailed)).contains("is in the email"))
            let body = try String(Self.site(nil).thanks(.unknown))
            #expect(body.contains("could not look up"))
            #expect(body.contains("If your payment went through"))
        }

        @Test func `the upgrade page says the app keeps working, and offers the loyalty price when one is sold`() throws {
            let page = try String(Self.site(nil, upgrade: "https://pay.example.com/loyal").upgrade("finch"))
            #expect(page.contains("keeps working"))
            #expect(page.contains("href=\"https://pay.example.com/loyal\""))
            #expect(page.contains("Upgrade Finch"))
            #expect(page.contains("Newer versions need another year of updates."))
            let unsold = try String(Self.site(nil).upgrade("finch"))
            #expect(unsold.contains("keeps working"))
            #expect(unsold.contains("mailto:help@example.com"))
            #expect(unsold.contains("Newer versions need a new license."))
            #expect(!unsold.contains("pay.example.com"))
        }

        @Test func `the webhook logs what came of each delivery it answers ok`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let site = try Self.site(counter.shop())
            for body in ["bought cs_test_1", "bought cs_test_1", "invoiced cs_test_1", "returned cs_test_1"] {
                let answer = await site.answer(try Self.request(.post, "/licenses/provider/webhook", headers: [("Provider-Signature", "test")], body: body))
                #expect(answer?.status == .ok)
            }
            #expect(await site.answer(try Self.request(.post, "/licenses/provider/webhook"))?.status == .badRequest)
            #expect(
                counter.log == [
                    "webhook: license sent", "webhook: already sent for this purchase", "webhook: a refund or dispute; the revoked list is read again",
                    "webhook: refused, no account signed it",
                ]
            )
        }

        @Test func `while the provider does not answer there is no revoked list, a buyer is told no more than before, and the log says why`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let site = try Self.site(counter.shop())
            counter.down = true
            let list = await site.answer(try Self.request(.get, "/licenses/revoked"))
            #expect(list?.status == .serviceUnavailable)
            #expect(Self.text(list) == "unavailable\n")
            #expect(Self.text(await site.answer(try Self.request(.get, "/licenses/thanks?session_id=cs_test_1"))).contains("could not look up"))
            let resent = site.resend(try Self.request(.post, "/licenses/resend", body: "email=buyer@example.com"))
            await resent.sending?.value
            #expect(resent.response.status == .ok)
            #expect(
                counter.log == [
                    "revoked list failed: the payment provider answered 503", "thanks lookup failed: the payment provider answered 503",
                    "resend failed: the payment provider answered 503",
                ]
            )
        }

        @Test func `a request that leaves something out is answered as one that names nothing`() async throws {
            let counter = Counter([.of("cs_test_1")])
            let site = try Self.site(counter.shop())
            #expect(await site.answer(.init(method: .options, target: .asterisk, headers: [], content: nil)) == nil)
            for body in ["", "name=buyer"] {
                let resent = site.resend(try Self.request(.post, "/licenses/resend", body: body))
                await resent.sending?.value
                #expect(resent.response.status == .ok)
            }
            #expect(counter.sent.isEmpty)
            #expect(Self.text(await site.answer(try Self.request(.get, "/licenses/upgrade"))).contains("The version of the app you have"))
        }
    }
#endif
