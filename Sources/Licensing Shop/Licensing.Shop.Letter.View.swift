#if Shop
    import Byte
    import CSS
    import Email
    import Email_HTML_Rendering
    public import HTML
    import ISO_8601_1
    import Licensing

    extension Licensing.Shop.Letter {
        /// The email of a purchase: the licences and what to do with them.
        public struct View: Sendable {
            let opening: String
            let question: String
            let cards: [Card]
            let products: [Licensing.Shop.Product]
            let catalogue: Licensing.Shop.Catalogue
        }
    }

    extension Licensing.Shop.Letter.View {
        var seller: Licensing.Shop.Seller { catalogue.seller }

        var text: String {
            let downloads = products.compactMap { product in product.download.map { "\nDownload \(product.name): \($0)" } }.joined()
            let terms = products.compactMap { product in
                product.terms.map { "\n\n\(product.name)'s terms of \($0.updated), which you agreed to at checkout:\n\n\($0.text)" }
            }
            .joined()
            return [
                opening,
                cards.map(\.text).joined(separator: "\n\n"),
                "Or open the app's License window and paste the key above.\(downloads)",
                "The license works offline and forever, for every version released before its updates end and every security fix to those versions. "
                    + "Lost it? Have it sent again at \(catalogue.resend).",
                "\(question) Reply to this email, or write to \(seller.support.address).\(terms)",
                seller.imprint,
            ]
            .joined(separator: "\n\n")
        }

        var html: String {
            let bytes = [Byte](document, configuration: .init(forceImportant: true, indentation: [], newline: [], reservedCapacity: 4096))
            return String(decoding: bytes.lazy.map(\.bitPattern), as: UTF8.self)
        }

        static let ink = "#1d2a24"
        static let muted = "#5b6b63"
        static let line = "#d9e0dc"
        static let page = "#fbfbf8"
        static let accent = "#1f4d3a"
        static let font = "-apple-system,BlinkMacSystemFont,'Helvetica Neue',sans-serif"

        static func day(_ date: ISO.`8601`.`1`.CalendarDate) -> String {
            let month =
                switch date.month {
                case 1: "January"
                case 2: "February"
                case 3: "March"
                case 4: "April"
                case 5: "May"
                case 6: "June"
                case 7: "July"
                case 8: "August"
                case 9: "September"
                case 10: "October"
                case 11: "November"
                default: "December"
                }
            return "\(date.day) \(month) \(date.year)"
        }
    }

    extension Licensing.Shop.Letter.View {
        var document: some HTML.Document.`Protocol` {
            Email::Email.HTML.Document(preheader: opening) {
                HTML.tr {
                    HTML.td {
                        Self.table {
                            Self.centered(seller.name, size: "24px", weight: "700", color: Self.ink, bottom: "24px")
                            Self.centered(opening, size: "15px", weight: nil, color: Self.muted, bottom: "16px")
                            if cards.count > 1 {
                                Self.centered("Your licenses", size: "30px", weight: "700", color: Self.ink, bottom: "16px")
                            }
                            HTML.ForEach(cards, id: \.self) { card in
                                Self.cards(card, single: cards.count == 1)
                            }
                            Self.card { help }
                            HTML.ForEach(products, id: \.self) { product in
                                if let terms = product.terms {
                                    Self.card { Self.agreed(terms, product.name) }
                                }
                            }
                            HTML.tr {
                                HTML.td { seller.imprint }
                                    .styled([
                                        "padding": "8px 0 0", "text-align": "center", "font-size": "12px", "line-height": "1.5", "color": Self.muted,
                                    ])
                            }
                        }
                        .attribute("lang", "en")
                        .styled(["max-width": "520px", "font-family": Self.font])
                    }
                    .attribute("align", "center")
                    .styled(["padding": "40px 16px"])
                }
            }
            .background(CSS.Color(.hex("fbfbf8")))
        }

        @HTML.Builder var help: some HTML.View {
            Self.paragraph("Need help?", size: "17px", weight: "600", color: Self.ink, margin: "0 0 6px")
            HTML.p {
                "The license works offline and forever, for every version released before its updates end and every security fix "
                "to those versions. Lost it? "
                Self.link(catalogue.resend, "Have it sent again")
                "."
            }
            .styled(["margin": "0 0 10px", "font-size": "15px", "line-height": "1.5", "color": Self.muted])
            HTML.p {
                "\(question) Reply to this email, or write to "
                Self.link("mailto:\(seller.support.address)", seller.support.address)
                "."
            }
            .styled(["margin": "0", "font-size": "15px", "line-height": "1.5", "color": Self.muted])
        }
    }

    extension Licensing.Shop.Letter.View {
        /// A table that lays out a letter: full width, no spacing, and read as no table.
        public static func table(@HTML.Builder _ rows: () -> some HTML.View) -> some HTML.View {
            HTML.table { rows() }
                .attribute("role", "presentation")
                .attribute("width", "100%")
                .attribute("cellpadding", "0")
                .attribute("cellspacing", "0")
        }

        static func card(@HTML.Builder _ inner: () -> some HTML.View) -> some HTML.View {
            HTML.tr {
                HTML.td {
                    table {
                        HTML.tr {
                            HTML.td { inner() }
                                .styled(["padding": "24px"])
                        }
                    }
                    .styled(["background": "#ffffff", "border-collapse": "separate", "border": "1px solid \(line)", "border-radius": "10px"])
                }
                .styled(["padding": "0 0 16px"])
            }
        }

        static func centered(_ text: String, size: String, weight: String?, color: String, bottom: String) -> some HTML.View {
            HTML.tr {
                HTML.td { text }
                    .styled(["padding": "0 0 \(bottom)", "text-align": "center", "font-size": size, "font-weight": weight, "color": color])
            }
        }

        static func paragraph(_ text: String, size: String, weight: String?, color: String, margin: String, centered: Bool = false) -> some HTML.View {
            HTML.p { text }
                .styled(["margin": margin, "font-size": size, "font-weight": weight, "color": color, "text-align": centered ? "center" : nil])
        }

        static func link(_ address: String, _ text: String) -> some HTML.View {
            HTML.a(href: .init(value: address)) { text }
                .styled(["color": accent])
        }

        static func row(_ label: String, @HTML.Builder _ value: () -> some HTML.View) -> some HTML.View {
            HTML.tr {
                HTML.td { label }
                    .styled(["padding": "8px 0", "font-size": "15px", "color": ink, "vertical-align": "top"])
                HTML.td { value() }
                    .styled(["padding": "8px 0 8px 16px", "font-size": "15px", "color": muted, "text-align": "right", "vertical-align": "top"])
            }
        }
    }

    extension Licensing.Shop.Letter.View {
        @HTML.Builder static func button(_ card: Licensing.Shop.Letter.Card, single: Bool) -> some HTML.View {
            if let thanks = card.thanks {
                HTML.a(href: .init(value: thanks)) { "Unlock \(card.unlock.name)" }
                    .styled([
                        "display": "block", "margin": "24px 0 12px", "padding": "12px 18px", "border": "1px solid \(accent)", "border-radius": "8px",
                        "background": accent, "color": page, "font-size": "17px", "font-weight": "600", "text-align": "center", "text-decoration": "none",
                    ])
                paragraph(
                    "Opens \(card.unlock.name) and activates your license. Or paste the key \(single ? "below" : "above") in its License window.",
                    size: "14px",
                    weight: nil,
                    color: muted,
                    margin: "0",
                    centered: true
                )
            }
        }

        static func place(_ address: String) -> String {
            var place = address[...]
            if let rest = address.split(separator: "://", maxSplits: 1, omittingEmptySubsequences: false).dropFirst().first { place = rest }
            return String(place.hasSuffix("/") ? place.dropLast() : place)
        }

        @HTML.Builder static func details(_ card: Licensing.Shop.Letter.Card) -> some HTML.View {
            table {
                row(card.given ? "Given" : "Bought") { day(card.license.issued) }
                row("Updates until") { day(card.license.until) }
                if let download = card.download {
                    row("Download") { link(download, place(download)) }
                }
            }
            paragraph("License key", size: "15px", weight: nil, color: ink, margin: "16px 0 6px")
            HTML.p { card.unlock.key }
                .styled([
                    "margin": "0", "padding": "12px", "border": "1px solid \(line)", "border-radius": "8px",
                    "font": "13px/1.5 ui-monospace,SFMono-Regular,Menlo,monospace", "color": ink, "word-break": "break-all",
                ])
        }

        @HTML.Builder static func cards(_ card: Licensing.Shop.Letter.Card, single: Bool) -> some HTML.View {
            if single {
                Self.card {
                    paragraph(card.unlock.name, size: "17px", weight: "600", color: ink, margin: "0", centered: true)
                    paragraph("Your license", size: "30px", weight: "700", color: ink, margin: "6px 0 0", centered: true)
                    button(card, single: true)
                }
                Self.card { details(card) }
            } else {
                Self.card {
                    paragraph(card.unlock.name, size: "17px", weight: "600", color: ink, margin: "0 0 8px")
                    details(card)
                    button(card, single: false)
                }
            }
        }

        @HTML.Builder static func agreed(_ terms: Licensing.Shop.Terms, _ name: String) -> some HTML.View {
            paragraph("\(name)'s terms", size: "17px", weight: "600", color: ink, margin: "0")
            paragraph("Of \(terms.updated), which you agreed to at checkout.", size: "14px", weight: nil, color: muted, margin: "4px 0 0")
            Licensing.Shop.Terms.View(terms: terms)
        }
    }
#endif
