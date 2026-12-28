#if Shop
    import Email
    import HTML
    import ISO_8601_1
    import Licensing
    import Testing

    @testable import Licensing_Shop

    @Suite struct `Licensing.Shop.Terms Tests` {
        static let markdown = """
            ---
            title: "Finch: terms"
            draft: true
            ---

            # Finch: terms

            <p class="meta"><a href="/finch/">Finch</a> · updated 2 November 2026</p>

            ## Who sells it

            A shop sells **Finch** through [Link](https://link.example.com/).
            See [Security](/security/).

            Email [finch@example.com](mailto:finch@example.com) or [write to us](mailto:help@example.com).

            ## License
            A license is for one person.
            """

        static func terms(_ more: String = "") throws -> Licensing.Shop.Terms {
            try #require(Licensing.Shop.Terms(markdown: markdown + more, site: Counter.uri("https://example.com")))
        }

        @Test func `the site's terms page becomes plain text with its date`() throws {
            let terms = try Self.terms()
            #expect(terms.updated == "2 November 2026")
            #expect(
                terms.text == """
                    Who sells it

                    A shop sells Finch through Link (https://link.example.com/). See Security (https://example.com/security/).

                    Email finch@example.com or write to us (help@example.com).

                    License

                    A license is for one person.
                    """
            )
        }

        @Test func `terms without a date are refused`() {
            #expect(Licensing.Shop.Terms(markdown: "# Terms\n\nText.", site: Counter.uri("https://example.com")) == nil)
            #expect(Licensing.Shop.Terms(markdown: "<p class=\"meta\">Finch</p>\n\nText.", site: Counter.uri("https://example.com")) == nil)
        }

        @Test func `the terms in HTML keep their headings and links, escaped`() throws {
            let html = try String(Licensing.Shop.Terms.View(terms: try Self.terms("\n\nA < B & C.")))
            #expect(html.contains("Who sells it</h3>"))
            #expect(html.contains("href=\"https://example.com/security/\""))
            #expect(html.contains(">Security</a>"))
            #expect(html.contains("href=\"mailto:finch@example.com\""))
            #expect(html.contains("A &lt; B &amp; C."))
            #expect(!html.contains("**"))
        }

        @Test func `the license email carries the terms agreed to at checkout, and still ends with the seller`() async throws {
            let counter = Counter([.of("cs_test_1")])
            #expect(try await counter.shop(terms: try Self.terms()).deliver("bought cs_test_1", signed: "test") == .sent)
            let letter = try #require(counter.sent.first)
            #expect(letter.plain.contains("Finch's terms of 2 November 2026, which you agreed to at checkout:\n\nWho sells it\n\n"))
            #expect(letter.plain.contains("A license is for one person."))
            #expect(letter.plain.hasSuffix("\n\nSeller · No. 1"))
            let html = letter.html
            #expect(html.contains(">Unlock Finch</a>"))
            #expect(html.contains("href=\"https://example.com/licenses/thanks?session_id=cs_test_1\""))
            #expect(html.contains(try #require(letter.keys.first)))
            #expect(html.contains(">example.com/finch</a>"))
            #expect(html.contains("30 October 2027"))
            #expect(html.contains("Who sells it</h3>"))
            #expect(html.contains("Seller · No. 1"))
            #expect(html.contains("<h3 style=\"margin:20px 0 6px;"))
            #expect(html.contains("border-collapse:separate;border:1px solid"))
            #expect(html.contains("lang=\"en\""))
            #expect(html.contains("content=\"light\""))
            #expect(html.contains("paste the key below in its License window."))
            #expect(html.contains("text-align:center\">Your license</p>"))
            #expect(html.contains("color:#1d2a24\">Need help?</p>"))
            #expect(!html.contains("<img") && !html.contains("src="))
        }

        @Test func `several licenses in one email share one heading, each in one card with its own button`() async throws {
            let counter = Counter([.of("cs_test_1"), .of("cs_test_2")])
            try await counter.shop().resend(Licensing.Email("buyer@example.com"), from: "192.0.2.1")
            let html = try #require(counter.sent.first).html
            #expect(html.ranges(of: ">Your licenses<").count == 1)
            #expect(html.ranges(of: ">Your license<").isEmpty)
            #expect(html.ranges(of: ">Unlock Finch</a>").count == 2)
            #expect(html.ranges(of: "Updates until").count == 2)
            #expect(html.ranges(of: "paste the key above in its License window.").count == 2)
        }

        @Test func `a heading ends the paragraph above it, and a site written with a slash at its end links the same`() throws {
            let terms = try #require(Licensing.Shop.Terms(markdown: Self.markdown + "\nIt is yours.\n## Refunds\nSee [Refunds](/refunds/).", site: Counter.uri("https://example.com/")))
            #expect(
                terms.blocks.suffix(4) == [
                    .heading("License"), .paragraph("A license is for one person. It is yours."),
                    .heading("Refunds"), .paragraph("See [Refunds](https://example.com/refunds/)."),
                ]
            )
        }

        @Test func `a download in the email is shown without its scheme`() async throws {
            let wren = Licensing.Shop.Product(id: "wren", name: "Wren", offers: ["link_wren"], download: Counter.uri("https://example.com/wren.dmg"))
            let counter = Counter([.of("cs_test_1", offer: "link_wren")])
            #expect(try await counter.shop(others: [wren]).deliver("bought cs_test_1", signed: "test") == .sent)
            #expect(try #require(counter.sent.first).html.contains(">example.com/wren.dmg</a>"))
        }

        @Test(arguments: [
            ("a [b [c](/d) e", "a b [c (https://example.com/d) e"), ("[](x) [a]() [a] (b)", "[](x) [a]() [a] (b)"), ("[a](b", "[a](b"), ("[a", "[a"),
            ("[a](b)[c](d)", "a (b)c (d)"), ("](a)", "](a)"), ("**[a](/b)** `c`", "a (https://example.com/b) c"),
        ])
        func `only a bracketed text with an address behind it is a link`(markdown: String, text: String) throws {
            let page = "<p class=\"meta\">updated 2 November 2026</p>\n\n" + markdown
            #expect(try #require(Licensing.Shop.Terms(markdown: page, site: Counter.uri("https://example.com"))).text == text)
        }

        @Test func `a page that opens with a line and never closes it is all text`() throws {
            let terms = try #require(Licensing.Shop.Terms(markdown: "---\n<p class=\"meta\">updated 2 November 2026 </p>\nText.", site: Counter.uri("https://example.com")))
            #expect(terms.updated == "2 November 2026")
            #expect(terms.text == "--- Text.")
        }

        @Test func `the license email writes a day with the name of its month`() throws {
            let days = try (1...12).map { try Licensing.Shop.Letter.View.day(ISO.`8601`.`1`.CalendarDate(year: 2027, month: $0, day: 9)) }
            #expect(
                days == [
                    "9 January 2027", "9 February 2027", "9 March 2027", "9 April 2027", "9 May 2027", "9 June 2027",
                    "9 July 2027", "9 August 2027", "9 September 2027", "9 October 2027", "9 November 2027", "9 December 2027",
                ]
            )
        }
    }
#endif
