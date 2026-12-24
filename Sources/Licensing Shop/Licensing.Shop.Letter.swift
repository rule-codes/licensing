#if Shop
    import HTML
    import IETF_RFC_3986
    public import Licensing
    import Package
    import Time

    extension Licensing.Shop {
        public struct Letter: Hashable, Sendable {
            public let to: Licensing.Email
            public let subject: String
            public let text: String
            public let html: String
            public let copied: Bool
        }
    }

    extension Licensing.Shop.Letter {
        init?(_ purchases: [Licensing.Shop.Purchase], _ occasion: Occasion, at now: Time.Instant, in shop: Licensing.Shop) {
            let owed = purchases.filter(shop.testers.admits).compactMap { purchase in
                shop.license(for: purchase).map { license in
                    Owed(license: license, mode: purchase.mode, thanks: purchase.unlocks(at: now) ? shop.catalogue.thanks(purchase.id) : nil)
                }
            }
            self.init(owed, occasion, in: shop)
        }

        init?(_ owed: [Owed], _ occasion: Occasion, in shop: Licensing.Shop) {
            let catalogue = shop.catalogue
            let cards = owed.compactMap { item in
                Licensing.Shop.Unlock(item.license, mode: item.mode, in: shop).map { unlock in
                    Card(
                        unlock: unlock,
                        license: item.license,
                        thanks: item.thanks,
                        download: catalogue[item.license.product]?.download.map { "\($0)" },
                        given: occasion == .gift
                    )
                }
            }
            guard let first = cards.first else { return nil }
            let products = Set(cards.map(\.license.product)).sorted { $0.underlying < $1.underlying }.compactMap { catalogue[$0] }
            let names = Set(products.map(\.name)).sorted().joined(separator: ", ")
            let view = View(opening: occasion.opening(cards.count), question: occasion.question, cards: cards, products: products, catalogue: catalogue)
            let html: String
            do throws(HTML.Render.Configuration.Error) {
                html = try view.html
            } catch {
                return nil
            }
            self.init(
                to: first.license.email,
                subject: cards.count == 1 ? "Your \(names) license" : "Your licenses: \(names)",
                text: view.text,
                html: html,
                copied: occasion == .gift
            )
        }
    }
#endif
