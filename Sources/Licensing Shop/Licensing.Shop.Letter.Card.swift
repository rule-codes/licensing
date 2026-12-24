#if Shop
    import ISO_8601_1
    import Licensing

    extension Licensing.Shop.Letter {
        struct Card: Hashable, Sendable {
            let unlock: Licensing.Shop.Unlock
            let license: Licensing.License
            let thanks: String?
            let download: String?
            let given: Bool
        }
    }

    extension Licensing.Shop.Letter.Card {
        var text: String {
            let page = thanks.map { "\n\nUnlock \(unlock.name) in one click: \($0)" } ?? ""
            return "\(unlock.name), \(given ? "given" : "bought") \(license.issued.extended), updates until \(license.until.extended):\n\n\(unlock.key)\(page)"
        }
    }
#endif
