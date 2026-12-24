#if Shop
    public import Byte
    import HTTP
    import Email
    import HTML
    import HTTP_Server
    import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Licensing
    import Package
    import WHATWG_URL_Form_Encoding

    extension Licensing.Shop {
        public struct Site: Sendable {
            public let catalogue: Catalogue
            public let shop: Licensing.Shop?
            public let frame: Frame
            public let hook: Hook
            public let caller: IETF.RFC.`9110`.Field.Name

            public init(catalogue: Catalogue, shop: Licensing.Shop?, frame: Frame, hook: Hook, caller: IETF.RFC.`9110`.Field.Name) {
                self.catalogue = catalogue
                self.shop = shop
                self.frame = frame
                self.hook = hook
                self.caller = caller
            }
        }
    }

    extension Licensing.Shop.Site {
        static let form = 16 << 10

        static func answer(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>, on site: Self) async -> IETF.RFC.`9110`.Message.Response<[Byte]>? {
            let path = request.target.path.map { "\($0)" } ?? ""
            let base = site.catalogue.root
            return switch (request.method, path) {
            case (.get, "\(base)/health"): site.health()
            case (.post, "\(site.hook.path)"): await site.webhook(request)
            case (.get, "\(base)/revoked"): await site.revoked()
            case (.get, "\(base)/upgrade"): .page(site.upgrade(.init(Self.query("product", of: request))))
            case (.get, "\(base)/resend"): .page(site.resend)
            case (.post, "\(base)/resend"): site.resend(request).response
            case (.get, "\(base)/thanks"): await site.thanks(request)
            default: nil
            }
        }

        public func answer(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) async -> IETF.RFC.`9110`.Message.Response<[Byte]>? {
            await Self.answer(request, on: self)
        }
    }

    extension Licensing.Shop.Site {
        static func field(_ name: String, in text: String) -> String? {
            for (key, value) in WHATWG.Form_URL_Encoded.Pairs(text) where key == name && !value.isEmpty { return value }
            return nil
        }

        static func query(_ name: String, of request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> String {
            request.target.query.flatMap { field(name, in: "\($0)") } ?? ""
        }

        func asker(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> String {
            request.headers[caller].last?.text.split(separator: ",").last.map { String($0.filter { !$0.isWhitespace }) } ?? ""
        }

        func health() -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            shop == nil ? .unconfigured : .init(text: "ok\n")
        }

        func webhook(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            guard let shop else { return .unconfigured }
            let delivery = Licensing.Checkout.Delivery(
                body: (request.content ?? []).map(\.bitPattern),
                signature: request.headers[hook.signature].first?.text,
                moment: shop.now()
            )
            do throws(Licensing.Shop.Failure) {
                switch try await shop.receive(delivery) {
                case .sent: shop.log("webhook: license sent")
                case .duplicate: shop.log("webhook: already sent for this purchase")
                case .ignored: break
                case .revoked: shop.log("webhook: a refund or dispute; the revoked list is read again")

                case .refused:
                    shop.log("webhook: refused, no account signed it")
                    return .init(text: "bad signature\n", status: .badRequest)
                }
                return .init(text: "ok\n")
            } catch {
                shop.log("webhook failed: \(error)")
                return .init(text: "failed\n", status: .internalServerError)
            }
        }

        func revoked() async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            guard let shop else { return .unconfigured }
            do throws(Licensing.Shop.Failure) {
                var response = IETF.RFC.`9110`.Message.Response<[Byte]>(text: "\(try await shop.revocations())\n")
                response.headers.append(.init(name: .cacheControl, value: .init(unchecked: "public, max-age=3600")))
                return response
            } catch {
                shop.log("revoked list failed: \(error)")
                return .init(text: "unavailable\n", status: .serviceUnavailable)
            }
        }

        func resend(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> (response: IETF.RFC.`9110`.Message.Response<[Byte]>, sending: Task<Void, Never>?) {
            guard let shop else { return (.unconfigured, nil) }
            let content = request.content ?? []
            guard content.count <= Self.form else { return (.init(status: .contentTooLarge, headers: [], content: []), nil) }
            let email = Licensing.Email(Self.field("email", in: String(decoding: content.map(\.bitPattern), as: UTF8.self)) ?? "")
            let asker = asker(request)
            let sending = Task {
                do throws(Licensing.Shop.Failure) {
                    try await shop.resend(email, from: asker)
                } catch {
                    shop.log("resend failed: \(error)")
                }
            }
            return (.page(sent), sending)
        }

        func thanks(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            let id = Self.query("session_id", of: request)
            var found = Licensing.Shop.Thanks.unknown
            if let shop {
                do throws(Licensing.Shop.Failure) {
                    found = try await shop.thanks(id, from: asker(request))
                } catch {
                    shop.log("thanks lookup failed: \(error)")
                }
            }
            return .page(thanks(found))
        }
    }

    extension Licensing.Shop.Site {
        func page<Content: HTML.View>(_ title: String, @HTML.Builder _ content: () -> Content) -> Licensing.Shop.Page<Content> {
            Licensing.Shop.Page(title: title, frame: frame, seller: catalogue.seller, content: content())
        }

        var write: some HTML.View {
            HTML.a(href: .init(value: "mailto:\(catalogue.seller.support.address)")) { catalogue.seller.support.address }
        }

        var downloads: some HTML.View {
            HTML.ForEach(catalogue.products, id: \.self) { product in
                if let download = product.download {
                    HTML.p { HTML.a(href: .init(value: "\(download)")) { "Download \(product.name)" } }
                }
            }
        }

        var again: some HTML.View {
            HTML.p {
                "Nothing arrived? "
                HTML.a(href: .init(value: "\(catalogue.root)/resend")) { "Have it sent again" }
                "."
            }
        }

        var questions: some HTML.View {
            HTML.p {
                "Questions? Write to "
                write
                "."
            }
        }
    }

    extension Licensing.Shop.Site {
        var resend: Licensing.Shop.Page<some HTML.View> {
            page("Send my license again") {
                HTML.p { "Enter the email address you bought with. If it bought a license, it is emailed to that address." }
                HTML.form(action: .init("\(catalogue.root)/resend"), method: .post) {
                    HTML.p {
                        HTML.Tag.Element(for: WHATWG.HTML.Input.Element.self) { HTML.Empty() }
                            .attribute("type", "email")
                            .attribute("name", "email")
                            .attribute("required", "")
                            .attribute("autocomplete", "email")
                            .attribute("placeholder", "you@example.com")
                        " "
                        HTML.button(type: .submit) { "Send" }
                    }
                }
            }
        }

        var sent: Licensing.Shop.Page<some HTML.View> {
            page("Check your email") {
                HTML.p { "If that address bought a license, it is on its way. It can take a few minutes; check your spam folder too." }
            }
        }

        func thanks(_ thanks: Licensing.Shop.Thanks) -> Licensing.Shop.Page<some HTML.View> {
            page(thanks == .refunded ? "Refunded" : "Thank you") {
                switch thanks {
                case .unlock(let unlock):
                    HTML.p {
                        HTML.a(href: .init(value: "\(unlock.link)")) { "Unlock \(unlock.name)" }
                            .attribute("class", "button primary")
                    }
                    HTML.p {
                        "This opens \(unlock.name) and activates your license. Don't have it yet? Download it first, open it once, "
                        "then come back and press Unlock."
                    }
                    downloads
                    HTML.p { "Your license key, also in your email:" }
                    HTML.pre { unlock.key }
                        .attribute("class", "key")
                    HTML.p { "Or open the app's License window and paste the key." }

                case .mailed:
                    HTML.p {
                        "Your license is in the email sent to the address you paid with. Open the app's License window and paste the "
                        "key from that email."
                    }
                    downloads
                    again

                case .pending:
                    HTML.p {
                        "Your payment has not come through yet. As soon as it does, your license is emailed to the address you paid "
                        "with. Some payment methods take a few days."
                    }
                    questions

                case .refunded:
                    HTML.p { "This purchase was refunded, so no license comes with it, and a license it gave before may no longer be used." }
                    HTML.p {
                        "Questions about the refund? Write to "
                        write
                        "."
                    }

                case .unknown:
                    HTML.p {
                        "This page could not look up your purchase. If your payment went through, your license is on its way to the "
                        "email address you paid with. Open the app's License window and paste the key from that email."
                    }
                    downloads
                    again
                    questions
                }
            }
        }

        func upgrade(_ id: Package.Product.Name) -> Licensing.Shop.Page<some HTML.View> {
            let product = catalogue[id]
            let name = product?.name ?? "the app"
            return page("Your updates have ended") {
                HTML.p {
                    "Your year of updates has ended. The version of \(name) you have keeps working, for good, and so does every "
                    "security fix to it."
                }
                if let link = product?.upgrade {
                    HTML.p {
                        "Newer versions need another year of updates. As a returning buyer you get it at the loyalty price, with a "
                        "new license emailed to you."
                    }
                    HTML.p {
                        HTML.a(href: .init(value: "\(link)")) { "Upgrade \(name)" }
                            .attribute("class", "button primary")
                    }
                    questions
                } else {
                    HTML.p {
                        "Newer versions need a new license. Write to "
                        write
                        " for a returning buyer's price."
                    }
                }
            }
        }
    }
#endif
