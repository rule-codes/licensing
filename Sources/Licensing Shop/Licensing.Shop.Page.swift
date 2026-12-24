#if Shop
    import Email
    import HTML
    import Licensing

    extension Licensing.Shop {
        struct Page<Content: HTML.View> {
            let title: String
            let frame: Frame
            let seller: Seller
            let content: Content
        }
    }

    extension Licensing.Shop.Page: HTML.Document.`Protocol` {
        var head: some HTML.View {
            HTML.meta(charset: "utf-8")
            HTML.meta(name: .viewport, content: "width=device-width, initial-scale=1")
            WHATWG.HTML.Title.Element { "\(title) · \(seller.name)" }
            HTML.link(href: .init(value: frame.stylesheet), rel: .stylesheet)
        }

        var body: some HTML.View {
            HTML.main {
                HTML.h1 { title }
                content
            }
            .attribute("lang", "en")
            HTML.footer {
                HTML.p {
                    HTML.ForEach(Array(frame.links.enumerated()), id: \.offset) { index, link in
                        if index > 0 { " · " }
                        HTML.a(href: .init(value: link.address)) { link.text }
                    }
                }
                HTML.p {
                    "\(frame.imprint) · "
                    HTML.a(href: .init(value: "mailto:\(seller.support.address)")) { seller.support.address }
                }
            }
            .attribute("lang", "en")
        }
    }
#endif
