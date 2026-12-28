#if Shop
    import Email
    import IETF_RFC_3986
    import IETF_RFC_8032
    import Licensing
    import Mail
    import Package
    import Synchronization
    import Time

    @testable import Licensing_Shop

    final class Counter: Sendable {
        static let live = signer(10)
        static let sandbox = signer(9)
        static let opened = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)

        // SAFETY: a lock and no actor, since the shop's clock and its log are synchronous closures that share this state.
        private let state: Mutex<State>

        init(_ bought: [Licensing.Shop.Purchase] = []) {
            self.state = Mutex(State(bought: bought))
        }
    }

    extension Counter {
        struct State {
            var bought: [Licensing.Shop.Purchase]
            var refunded: [String] = []
            var marked: Set<String> = []
            var lookups: [String] = []
            var reads = 0
            var sent: [Email] = []
            var failing: Set<String> = []
            var unmarkable = false
            var down = false
            var log: [String] = []
            var now = Counter.opened
        }

        var refunded: [String] {
            get { state.withLock { $0.refunded } }
            set { state.withLock { $0.refunded = newValue } }
        }

        var failing: Set<String> {
            get { state.withLock { $0.failing } }
            set { state.withLock { $0.failing = newValue } }
        }

        var unmarkable: Bool {
            get { state.withLock { $0.unmarkable } }
            set { state.withLock { $0.unmarkable = newValue } }
        }

        var down: Bool {
            get { state.withLock { $0.down } }
            set { state.withLock { $0.down = newValue } }
        }

        var now: Time.Instant {
            get { state.withLock { $0.now } }
            set { state.withLock { $0.now = newValue } }
        }

        var marked: Set<String> { state.withLock { $0.marked } }

        var lookups: [String] { state.withLock { $0.lookups } }

        var reads: Int { state.withLock { $0.reads } }

        var sent: [Email] { state.withLock { $0.sent } }

        var log: [String] { state.withLock { $0.log } }
    }

    extension Counter {
        static func uri(_ text: String) -> IETF.RFC.`3986`.URI { .init(unchecked: text) }

        static func address(_ text: String) -> Email.Address {
            do { return try Email.Address(text) } catch { preconditionFailure("\(text) is an address") }
        }

        static func catalogue(
            terms: Licensing.Shop.Terms? = nil,
            upgrade: String? = nil,
            others: [Licensing.Shop.Product] = []
        ) -> Licensing.Shop.Catalogue {
            Licensing.Shop.Catalogue(
                products: [
                    Licensing.Shop.Product(
                        id: "finch",
                        name: "Finch",
                        offers: ["link_finch"],
                        download: uri("https://example.com/finch/"),
                        upgrade: upgrade.map(uri),
                        terms: terms
                    )
                ] + others,
                seller: Licensing.Shop.Seller(
                    name: "Seller",
                    imprint: "Seller · No. 1",
                    sender: address("licenses@example.com"),
                    support: address("help@example.com")
                ),
                base: uri("https://example.com/licenses")
            )
        }

        static let ninth = Licensing.Shop.Product(id: "9finch", name: "Ninth", offers: ["link_ninth"])

        func advance(_ seconds: Int) { state.withLock { $0.now = $0.now.advanced(by: .seconds(seconds)) } }

        private func answer<Answer: Sendable>(_ read: (State) -> Answer) throws(Licensing.Checkout.Failure) -> Answer {
            guard let answer = state.withLock({ $0.down ? nil : read($0) }) else { throw .unavailable(503) }
            return answer
        }

        func account(_ mode: Licensing.Mode) -> Licensing.Shop.Account {
            let prefix = mode == .live ? "cs_live_" : "cs_test_"
            let secret = mode == .live ? "live" : "test"
            return Licensing.Shop.Account(
                purchases: Licensing.Shop.Purchases(
                    read: { input throws(Licensing.Checkout.Failure) in
                        guard input.delivery.signature == secret else { throw .forged }
                        let words = String(decoding: input.delivery.body, as: UTF8.self).split(separator: " ").map(String.init)
                        guard words.count == 2 else { throw .malformed }
                        let claimed: Licensing.Mode = words[1].contains("live") ? .live : .test
                        switch words[0] {
                        case "bought": return self.state.withLock { $0.bought.first { $0.id == words[1] } }.map { .bought($0) } ?? .other(claimed)
                        case "returned": return .returned(claimed)
                        default: return .other(claimed)
                        }
                    },
                    bought: { input throws(Licensing.Checkout.Failure) in try self.answer { $0.bought.filter { $0.email?.written.lowercased() == input.email.written.lowercased() } } },
                    find: { input throws(Licensing.Checkout.Failure) in
                        self.state.withLock { $0.lookups.append(input.id) }
                        return try self.answer { $0.bought.first { $0.id == input.id } }
                    },
                    mailed: { input throws(Licensing.Checkout.Failure) in try self.answer { $0.marked.contains(input.id) } },
                    mark: { input throws(Licensing.Checkout.Failure) in
                        if self.state.withLock({ $0.unmarkable }) { throw .unavailable(403) }
                        _ = self.state.withLock { $0.marked.insert(input.id) }
                    },
                    all: { _ throws(Licensing.Checkout.Failure) in try self.answer { $0.bought } },
                    refunded: { _ throws(Licensing.Checkout.Failure) in
                        self.state.withLock { $0.reads += 1 }
                        return try self.answer { $0.refunded.filter { $0.hasPrefix(prefix) } }
                    }
                ),
                names: { $0.hasPrefix(prefix) }
            )
        }

        func shop(
            modes: [Licensing.Mode] = [.live, .test],
            testers: Set<String> = ["@example.com"],
            live: IETF.RFC.`8032`.Ed25519.PrivateKey = Counter.live,
            test: IETF.RFC.`8032`.Ed25519.PrivateKey? = Counter.sandbox,
            terms: Licensing.Shop.Terms? = nil,
            others: [Licensing.Shop.Product] = []
        ) -> Licensing.Shop {
            Licensing.Shop(
                catalogue: Self.catalogue(terms: terms, others: others),
                signers: .init(live: live, test: test),
                accounts: Dictionary(uniqueKeysWithValues: modes.map { ($0, account($0)) }),
                testers: .init(testers),
                mail: Mail.Sender(
                    sendLetter: { input throws(Mail.Undelivered) in
                        let to = input.letter.to.map(\.address)
                        guard self.state.withLock({ $0.failing.isDisjoint(with: to) }) else { throw .unavailable }
                        self.state.withLock { $0.sent.append(input.letter) }
                    },
                    sendLetters: { input in input.letters.map { _ in .failure(.unavailable) } }
                ),
                log: { line in self.state.withLock { $0.log.append(line) } },
                now: { self.state.withLock { $0.now } }
            )
        }

    }

    extension Licensing.Shop {
        func deliver(_ body: String, signed signature: String?) async throws(Failure) -> Outcome {
            try await receive(.init(body: Array(body.utf8), signature: signature, moment: now()))
        }
    }

    extension Licensing.Shop.Purchase {
        static func of(
            _ id: String,
            _ email: String? = "buyer@example.com",
            payment: Payment = .paid,
            offer: String? = "link_finch",
            created: Time.Instant = Counter.opened,
            refunded: Bool? = false
        ) -> Self {
            Self(
                id: id,
                mode: id.contains("live") ? .live : .test,
                created: created,
                payment: payment,
                offer: offer,
                email: email.map { Licensing.Email($0) },
                refunded: refunded
            )
        }
    }

    extension Email {
        var plain: String { (body.text(of: "plain") ?? "").replacing("\r\n", with: "\n") }
        var html: String { body.text(of: "html") ?? "" }

        var keys: [String] {
            plain.split(whereSeparator: \.isNewline).map(String.init).filter { $0.contains(".") && !$0.contains(" ") }
        }
    }

    extension Licensing.Shop.Thanks {
        var unlock: Licensing.Shop.Unlock? {
            guard case .unlock(let unlock) = self else { return nil }
            return unlock
        }
    }
#endif
