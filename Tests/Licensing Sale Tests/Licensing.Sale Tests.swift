import Cardinal
import ISO_4217
import Licensing
import Licensing_Sale
import Licensing_Schema
import Licensing_Store
import Licensing_Test_Support
import SQLite
import SQLite_SQL
import Standard_Library_Extensions_Test_Support
import Testing
import Time

@Suite struct `Licensing.Sale Tests` {
    static let ada = Licensing.Creator(rawValue: "ada")
    static let grace = Licensing.Creator(rawValue: "grace")

    static func at(_ seconds: Int64) -> Time.Instant { Time.Instant(secondsSinceUnixEpoch: seconds) }

    static let signed = "signed"
    static let payment = "cs_test_a1B2c3D4e5F6g7H8"

    actor Letters {
        var sent: [Licensing.Grant] = []
        var failing = false
        func send(_ grant: Licensing.Grant) throws(Licensing.Unavailable) {
            if failing { throw Licensing.Unavailable() }
            sent.append(grant)
        }
        func fail(_ failing: Bool) { self.failing = failing }
    }

    static func paid(_ payment: String = payment, subscription: String? = "sub_1", holder: String? = nil, customer: String? = nil, intent: String? = nil) -> Licensing.Checkout.Event {
        .paid(
            .init(
                payment: payment,
                licensee: "Example B.V.",
                email: .init("buyer@example.com"),
                plan: "small",
                term: subscription == nil ? .once : .yearly,
                amount: 605_000,
                currency: .eur,
                subscription: subscription,
                test: true,
                holder: holder,
                customer: customer,
                intent: intent
            )
        )
    }

    static let events: [String: Licensing.Checkout.Event] = [
        "paid": paid(),
        "once": paid("cs_test_once0001", subscription: nil),
        "intent": paid("cs_test_once0002", subscription: nil, intent: "pi_once"),
        "unsettled": paid("cs_test_once0003", subscription: nil, intent: "pi_down"),
        "account": paid(holder: "buyer@example.com", customer: "cus_1"),
        "invoice": .received(id: "in_1", subscription: "sub_1", amount: 605_000, tax: 105_000, currency: .eur, test: true),
        "feed": .received(id: "in_2", subscription: "sub_1", amount: 605_000, tax: 105_000, currency: .eur, test: true),
        "returned": .refunded(intent: "pi_in_1", total: 302_500, test: true),
        "emptied": .refunded(intent: "pi_in_1", total: 605_000, test: true),
        "elsewhere": .refunded(intent: "pi_unknown", total: 1, test: true),
        "later": .received(id: "in_3", subscription: "sub_1", amount: 605_000, tax: 105_000, currency: .eur, test: true),
        "ended": .ended(subscription: "sub_1"),
        "other": .other,
    ]

    static func checkout() -> Licensing.Checkout {
        Licensing.Checkout(
            open: { input throws(Licensing.Checkout.Failure) in "https://pay.example/" + input.purchase.plan },
            manage: { input throws(Licensing.Checkout.Failure) in "https://pay.example/manage/" + input.customer },
            read: { input throws(Licensing.Checkout.Failure) in
                guard input.delivery.signature == signed else { throw .forged }
                let name = String(decoding: input.delivery.body, as: UTF8.self)
                guard name != "down" else { throw .unavailable(503) }
                guard let event = events[name] else { throw .malformed }
                return event
            },
            settlement: { input throws(Licensing.Checkout.Failure) in
                switch input.reference {
                case .intent("pi_down"): throw .unavailable(503)
                case .intent(let intent): return Licensing.Checkout.Settled(intent: intent, fee: 5_000)
                case .invoice(let invoice): return Licensing.Checkout.Settled(intent: "pi_" + invoice, fee: invoice == "in_2" ? 10_000 : .zero)
                }
            }
        )
    }

    static func sale(letters: Letters) async throws -> Licensing.Sale {
        try await sale(letters: letters, over: SQLite.Database())
    }

    static func sale(letters: Letters, over database: SQLite.Database) async throws -> Licensing.Sale {
        try await Licensing.Schema.migrate(database)
        return Licensing.Sale(
            grants: Licensing.Grants(database),
            checkout: checkout(),
            prefix: "RC",
            letter: { grant throws(Licensing.Unavailable) in try await letters.send(grant) }
        )
    }

    static func delivery(_ name: String, at moment: Int64 = 1_800_000_000, signature: String? = signed) -> Licensing.Checkout.Delivery {
        .init(body: Array(name.utf8), signature: signature, moment: at(moment))
    }

    @Test(.hang) func `a confirmed payment gives one licence and one letter, however often it is reported`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        let first = try await sale.receive(Self.delivery("paid"))
        guard case .granted(let grant) = first else {
            Issue.record("\(first)")
            return
        }
        #expect(grant.number == "RC-E5F6G7H8")
        #expect(grant.mailed == Self.at(1_800_000_000))
        #expect(try await sale.grants.grant(payment: Self.payment) == grant)
        let again = try await sale.receive(Self.delivery("paid", at: 1_800_000_100))
        #expect(again == .known(grant))
        #expect(
            await letters.sent == [
                Licensing.Grant(
                    number: "RC-E5F6G7H8",
                    licensee: "Example B.V.",
                    email: .init("buyer@example.com"),
                    plan: "small",
                    term: .yearly,
                    amount: 605_000,
                    currency: .eur,
                    since: Self.at(1_800_000_000),
                    payment: Self.payment,
                    subscription: "sub_1",
                    test: true
                )
            ]
        )
    }

    @Test(.hang) func `a letter that failed goes out when the payment is reported again`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        await letters.fail(true)
        await #expect(throws: Licensing.Sale.Failure.unavailable) { try await sale.receive(Self.delivery("paid")) }
        #expect(try await sale.grants.grant(payment: Self.payment)?.mailed == nil)
        await letters.fail(false)
        guard case .granted = try await sale.receive(Self.delivery("paid")) else {
            Issue.record("not granted")
            return
        }
        #expect(await letters.sent.count == 1)
    }

    @Test(.hang) func `a delivery the checkout refuses, cannot read or does not know gives nothing`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        await #expect(throws: Licensing.Sale.Failure.forged) { try await sale.receive(Self.delivery("paid", signature: nil)) }
        await #expect(throws: Licensing.Sale.Failure.malformed) { try await sale.receive(Self.delivery("no event")) }
        await #expect(throws: Licensing.Sale.Failure.unavailable) { try await sale.receive(Self.delivery("down")) }
        #expect(try await sale.receive(Self.delivery("other")) == .ignored)
        #expect(await letters.sent.isEmpty)
        #expect(try await sale.grants.grant(payment: Self.payment) == nil)
    }

    @Test(.hang) func `a licence given without a payment is kept and mailed once, with its scope and its end`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        let gift = Licensing.Grant(
            number: Licensing.Grant.number("RC", for: "gift_contribution_42"),
            licensee: "Maker B.V.",
            email: .init("maker@example.org"),
            plan: "contribution",
            term: .once,
            amount: 0,
            currency: .eur,
            since: Self.at(1_800_000_000),
            payment: "gift_contribution_42",
            subscription: nil,
            test: false,
            scope: "html",
            until: Self.at(1_831_536_000)
        )
        let first = try await sale.give(gift, at: Self.at(1_800_000_000))
        let second = try await sale.give(gift, at: Self.at(1_800_000_500))
        #expect(first == second)
        #expect(first.mailed == Self.at(1_800_000_000))
        #expect(first.scope == "html")
        #expect(first.until == Self.at(1_831_536_000))
        #expect(await letters.sent == [gift])
    }

    @Test(.hang) func `the end of a licence given without a payment moves, its holder is reminded once, and a paid one keeps its end`() async throws {
        let sale = try await Self.sale(letters: Letters())
        let gift = Licensing.Grant(
            number: Licensing.Grant.number("RC", for: "gift_holder_7"),
            licensee: "Maker B.V.",
            email: .init("maker@example.org"),
            plan: "free-revenue",
            term: .once,
            amount: 0,
            currency: .eur,
            since: Self.at(1_800_000_000),
            payment: "gift_holder_7",
            subscription: nil,
            test: false,
            until: Self.at(1_831_536_000)
        )
        _ = try await sale.give(gift, at: Self.at(1_800_000_000))
        #expect(try await sale.grants.lapsing(before: Self.at(1_831_000_000)).isEmpty)
        #expect(try await sale.grants.lapsing(before: Self.at(1_831_600_000)).map(\.payment) == ["gift_holder_7"])
        try await sale.grants.reminded(payment: "gift_holder_7", moment: Self.at(1_829_000_000))
        #expect(try await sale.grants.lapsing(before: Self.at(1_831_600_000)).isEmpty)
        let moved = try await sale.grants.extended(payment: "gift_holder_7", until: Self.at(1_863_072_000))
        #expect(moved?.until == Self.at(1_863_072_000))
        #expect(moved?.reminded == nil)
        #expect(try await sale.grants.grant(payment: "gift_holder_7") == moved)
        #expect(try await sale.grants.lapsing(before: Self.at(1_863_100_000)).map(\.payment) == ["gift_holder_7"])
        #expect(try await sale.grants.extended(payment: "gift_nobody", until: Self.at(1)) == nil)

        #expect(try await sale.receive(Self.delivery("paid")) != .ignored)
        let paid = try #require(try await sale.grants.grant(payment: Self.payment))
        #expect(try await sale.grants.extended(payment: paid.payment, until: Self.at(1)) == nil)
        #expect(try await sale.grants.grant(payment: paid.payment) == paid)
    }

    @Test(.hang) func `a renewal that ends ends its licence, and a licence paid once has none`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        _ = try await sale.receive(Self.delivery("once"))
        #expect(try await sale.grants.grant(payment: "cs_test_once0001")?.term == .once)
        #expect(try await sale.receive(Self.delivery("ended", at: 1_800_000_500)) == .ended(1))
        #expect(try await sale.receive(Self.delivery("ended", at: 1_800_000_600)) == .ended(0))
        #expect(try await sale.grants.grant(payment: Self.payment)?.ended == Self.at(1_800_000_500))
        #expect(try await sale.grants.grant(payment: "cs_test_once0001")?.ended == nil)
    }

    @Test(.hang) func `a purchase by an account gives that account the licence, with its customer`() async throws {
        let sale = try await Self.sale(letters: Letters())
        guard case .granted(let grant) = try await sale.receive(Self.delivery("account")) else {
            Issue.record("not granted")
            return
        }
        #expect(grant.holder == "buyer@example.com")
        #expect(grant.customer == "cus_1")
        #expect(try await sale.grants.held(holder: "buyer@example.com").map(\.number) == [grant.number])
        #expect(try await sale.grants.held(holder: "other@example.com").isEmpty)
    }

    @Test(.hang) func `a test payment gives no right, though its holder can still read it as a test purchase`() async throws {
        let sale = try await Self.sale(letters: Letters())
        func grant(_ payment: String, test: Bool) -> Licensing.Grant {
            Licensing.Grant(
                number: Licensing.Grant.number("RC", for: payment),
                licensee: "Example B.V.",
                email: .init("buyer@example.com"),
                plan: "small",
                term: .yearly,
                amount: 605_000,
                currency: .eur,
                since: Self.at(1_800_000_000),
                payment: payment,
                subscription: nil,
                test: test,
                until: Self.at(1_831_536_000),
                holder: "buyer@example.com"
            )
        }
        _ = try await sale.grants.record(grant: grant("cs_live_0000001", test: false))
        _ = try await sale.grants.record(grant: grant("cs_test_0000002", test: true))
        #expect(try await sale.grants.entitled(holder: "buyer@example.com").map(\.payment) == ["cs_live_0000001"])
        #expect(try await sale.grants.grant(payment: "cs_test_0000002")?.test == true)
        #expect(try await sale.grants.held(holder: "buyer@example.com").count == 2)
        #expect(try await sale.grants.lapsing(before: Self.at(1_831_600_000)).map(\.payment) == ["cs_live_0000001"])
    }

    @Test func `a purchase holds the email and company of its buyer`() {
        let purchase = Licensing.Purchase(
            plan: "small",
            label: "Small",
            term: .yearly,
            amount: 1,
            currency: .eur,
            paid: "a",
            left: "b",
            email: .init("buyer@example.com"),
            company: "Example B.V."
        )
        #expect(purchase.email == .init("buyer@example.com"))
        #expect(purchase.company == "Example B.V.")
    }

    @Test func `the pool is the share of a payment, divided by weight and then over creators, and loses no unit`() throws {
        let pool = Licensing.Pool(
            percent: 50,
            packages: [
                .init(name: "html", weight: 10, creators: [Self.ada, Self.grace]),
                .init(name: "json", weight: 3, creators: [Self.ada]),
            ]
        )
        let parts = try Licensing.Pool.parts(of: 100_001, over: ["json", "html", "byte", "html"], in: pool)
        #expect(
            parts == [
                .init(package: "byte", creator: nil, amount: 3_572),
                .init(package: "html", creator: Self.ada, amount: 17_857),
                .init(package: "html", creator: Self.grace, amount: 17_857),
                .init(package: "json", creator: Self.ada, amount: 10_714),
            ]
        )
        #expect(try parts.map(\.amount).reduce(Cardinal.zero) { try $0.add.exact($1) } == 50_000)
        #expect(try Licensing.Pool.parts(of: 0, over: ["html"], in: pool).isEmpty)
        #expect(try Licensing.Pool.parts(of: 100_000, over: [], in: pool).isEmpty)
        #expect(try Licensing.Pool.statement(for: Self.grace, of: [(100_001, ["html", "json", "byte"]), (200, ["html"])], in: pool).map(\.amount) == [17_857, 50])
    }

    @Test(.hang) func `a dependency list is read from Package.resolved and kept with the licence`() async throws {
        let resolved = #"{"pins":[{"identity":"json","kind":"remoteSourceControl"},{"identity":"html"},{"identity":"json"}],"version":3}"#
        #expect(Licensing.Grant.dependencies(resolved: resolved) == ["html", "json"])
        #expect(Licensing.Grant.dependencies(resolved: "{}") == nil)
        #expect(Licensing.Grant.dependencies(resolved: "no file") == nil)
        let sale = try await Self.sale(letters: Letters())
        guard case .granted(let grant) = try await sale.receive(Self.delivery("paid")) else {
            Issue.record("no licence")
            return
        }
        try await sale.grants.depends(payment: grant.payment, dependencies: ["html", "json"], moment: Self.at(1_800_000_000))
        #expect(try await sale.grants.grant(payment: grant.payment)?.dependencies == ["html", "json"])
    }

    @Test(.hang) func `money received is noted once, for a renewal and for a licence paid once, and a statement divides it`() async throws {
        let sale = try await Self.sale(letters: Letters())
        guard case .granted(let yearly) = try await sale.receive(Self.delivery("paid")) else {
            Issue.record("no licence")
            return
        }
        try await sale.grants.depends(payment: yearly.payment, dependencies: ["html", "json"], moment: Self.at(1_800_000_000))
        #expect(try await sale.receive(Self.delivery("invoice")) == .received(true))
        #expect(try await sale.receive(Self.delivery("invoice")) == .received(false))
        _ = try await sale.receive(Self.delivery("once", at: 1_800_000_100))

        let counted = try await sale.grants.receipts(from: Self.at(0), until: Self.at(2_000_000_000))
        #expect(counted.map(\.receipt.id) == ["in_1", "cs_test_once0001"])
        #expect(counted.map(\.receipt.net) == [500_000, 605_000])
        #expect(counted.map(\.dependencies) == [["html", "json"], []])

        let pool = Licensing.Pool(percent: 50, packages: [.init(name: "html", weight: 3, creators: [Self.ada]), .init(name: "json", creators: [Self.grace])])
        let lines = try await Licensing.Sale.statement(for: Self.ada, from: Self.at(0), until: Self.at(2_000_000_000), by: pool, mode: .test, in: sale)
        #expect(lines == [.init(receipt: "in_1", currency: .eur, part: .init(package: "html", creator: Self.ada, amount: 187_500))])
        #expect(try await Licensing.Sale.statement(for: Self.ada, from: Self.at(0), until: Self.at(2_000_000_000), by: pool, in: sale).isEmpty)

        try await sale.grants.depends(payment: "cs_test_once0001", dependencies: ["html"], moment: Self.at(1_800_000_100))
        let spread = Licensing.Pool(percent: 50, packages: pool.packages, years: 5)
        let year: Int64 = 365 * 86_400
        let first = try await Licensing.Sale.statement(for: Self.ada, from: Self.at(1_800_000_100), until: Self.at(1_800_000_100 + year), by: spread, mode: .test, in: sale)
        #expect(first.map(\.part.amount) == [60_500])
        let third = try await Licensing.Sale.statement(for: Self.ada, from: Self.at(1_800_000_100 + 2 * year), until: Self.at(1_800_000_100 + 3 * year), by: spread, mode: .test, in: sale)
        #expect(third.map(\.part.amount) == [60_500])
        let sixth = try await Licensing.Sale.statement(for: Self.ada, from: Self.at(1_800_000_100 + 5 * year), until: Self.at(1_800_000_100 + 6 * year), by: spread, mode: .test, in: sale)
        #expect(sixth.isEmpty)
    }

    actor Ledger {
        var paid: [Licensing.Payout] = []
        func record(_ payout: Licensing.Payout) -> String {
            paid.append(payout)
            return "po_\(paid.count)"
        }
    }

    static func payouts(_ ledger: Ledger, ready: Bool = true) -> Licensing.Payouts {
        Licensing.Payouts(
            open: { _ throws(Licensing.Payout.Failure) in "acct_1" },
            onboard: { _ throws(Licensing.Payout.Failure) in "https://pay.example/onboard" },
            ready: { _ throws(Licensing.Payout.Failure) in ready },
            pay: { input throws(Licensing.Payout.Failure) in await ledger.record(input.payout) }
        )
    }

    static let pool = Licensing.Pool(percent: 50, packages: [.init(name: "html", creators: [Self.ada])])

    @Test(.hang) func `a second payout run pays nothing that was already paid`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        let period = Licensing.Payout.Period(from: Self.at(1_799_000_000), until: Self.at(1_801_000_000))
        let ledger = Ledger()
        let first = try await Licensing.Sale.pay(Self.ada, to: "acct_1", in: period, by: Self.pool, mode: .test, over: Self.payouts(ledger), in: sale)
        let second = try await Licensing.Sale.pay(Self.ada, to: "acct_1", in: period, by: Self.pool, mode: .test, over: Self.payouts(ledger), in: sale)
        #expect(first.map(\.payout.amount) == [250_000])
        #expect(first.map(\.reference) == ["po_1"])
        #expect(second.isEmpty)
        #expect(await ledger.paid.count == 1)
        let owed = try #require(first.first?.payout)
        let other = Licensing.Payout(creator: Self.grace, period: owed.period, currency: owed.currency, amount: owed.amount, shares: owed.shares, test: owed.test)
        #expect(try await sale.grants.settled(payout: owed) == "po_1")
        #expect(try await sale.grants.settled(payout: other) == nil)
    }

    @Test(.hang) func `a refund is taken off the next statement and payout of the creator it touched`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        let refund = Licensing.Refund(id: "re_1", receipt: "in_1", amount: 100_000, currency: .eur, moment: Self.at(1_800_000_500), test: true)
        #expect(try await Licensing.Sale.refund(refund, in: sale))
        #expect(try await Licensing.Sale.refund(refund, in: sale) == false)
        let period = Licensing.Payout.Period(from: Self.at(1_799_000_000), until: Self.at(1_801_000_000))
        let lines = try await Licensing.Sale.refunds(for: Self.ada, from: period.from, until: period.until, by: Self.pool, mode: .test, in: sale)
        #expect(lines.map(\.part.amount) == [50_000])
        #expect(try await Licensing.Sale.refunds(for: Self.grace, from: period.from, until: period.until, by: Self.pool, mode: .test, in: sale).isEmpty)
        #expect(try await Licensing.Sale.payouts(for: Self.ada, in: period, by: Self.pool, mode: .test, in: sale).map(\.amount) == [200_000])
        let later = Licensing.Payout.Period(from: period.until, until: Self.at(1_803_000_000))
        #expect(try await Licensing.Sale.refunds(for: Self.ada, from: later.from, until: later.until, by: Self.pool, mode: .test, in: sale).isEmpty)
    }

    @Test(.hang) func `a processor fee is taken off a receipt before its share is counted`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("feed"))
        let counted = try await sale.grants.receipts(from: Self.at(0), until: Self.at(2_000_000_000))
        #expect(counted.map(\.receipt.net) == [490_000])
        let lines = try await Licensing.Sale.statement(for: Self.ada, from: Self.at(0), until: Self.at(2_000_000_000), by: Self.pool, mode: .test, in: sale)
        #expect(lines.map(\.part.amount) == [245_000])
    }

    @Test func `partial refunds of a sale with a fee take back exactly what it credited`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("feed"))
        for (id, amount, tax, moment) in [("re_1", 100_000, 17_355, 1_800_000_500), ("re_2", 505_000, 87_645, 1_800_000_600)] as [(String, Cardinal, Cardinal, Int64)] {
            let refund = Licensing.Refund(id: id, receipt: "in_2", amount: amount, tax: tax, currency: .eur, moment: Self.at(moment), test: true)
            #expect(try await Licensing.Sale.refund(refund, in: sale))
        }
        let lines = try await Licensing.Sale.refunds(for: Self.ada, from: Self.at(1_799_000_000), until: Self.at(1_801_000_000), by: Self.pool, mode: .test, in: sale)
        #expect(try lines.reduce(Cardinal.zero) { try $0.add.exact($1.part.amount) } == 245_000)
    }

    @Test func `refunds that add up to more than any amount give no payout and take no further refund`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        for id in ["re_1", "re_2", "re_3"] {
            let refund = Licensing.Refund(id: id, receipt: "in_1", amount: Cardinal(UInt(Int.max)), tax: 0, currency: .eur, moment: Self.at(1_800_000_500), test: true)
            #expect(try await Licensing.Sale.refund(refund, in: sale))
        }
        let period = Licensing.Payout.Period(from: Self.at(1_799_000_000), until: Self.at(1_801_000_000))

        await #expect(throws: Licensing.Unavailable()) { try await Licensing.Sale.payouts(for: Self.ada, in: period, by: Self.pool, mode: .test, in: sale) }
        await #expect(throws: Licensing.Unavailable()) { try await sale.grants.returned(intent: "pi_in_1", total: 302_500, moment: Self.at(1_800_000_600), test: true) }
    }

    @Test func `a refund event is recorded once, by what it returns beyond what was already returned`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        let period = Licensing.Payout.Period(from: Self.at(1_799_000_000), until: Self.at(1_801_000_000))
        func owed() async throws -> [Cardinal] {
            try await Licensing.Sale.payouts(for: Self.ada, in: period, by: Self.pool, mode: .test, in: sale).map(\.amount)
        }
        #expect(try await owed() == [250_000])

        #expect(try await sale.receive(Self.delivery("returned", at: 1_800_000_500)) == .refunded(true))
        #expect(try await sale.receive(Self.delivery("returned", at: 1_800_000_600)) == .refunded(false))
        #expect(try await owed() == [125_000])

        #expect(try await sale.receive(Self.delivery("emptied", at: 1_800_000_700)) == .refunded(true))
        #expect(try await sale.receive(Self.delivery("returned", at: 1_800_000_800)) == .refunded(false))
        #expect(try await owed().isEmpty)
        #expect(try await sale.receive(Self.delivery("elsewhere")) == .refunded(false))
    }

    static let january = Licensing.Payout.Period(from: at(1_798_761_600), until: at(1_801_440_000))
    static let february = Licensing.Payout.Period(from: at(1_801_440_000), until: at(1_803_859_200))
    static let march = Licensing.Payout.Period(from: at(1_803_859_200), until: at(1_806_537_600))
    static let april = Licensing.Payout.Period(from: at(1_806_537_600), until: at(1_809_129_600))
    static let may = Licensing.Payout.Period(from: at(1_809_129_600), until: at(1_811_808_000))

    static func owed(_ period: Licensing.Payout.Period, in sale: Licensing.Sale) async throws -> [Cardinal] {
        try await Licensing.Sale.payouts(for: ada, in: period, by: pool, mode: .test, in: sale).map(\.amount)
    }

    @Test(.hang) func `a new list at a renewal divides no earlier payment again`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["json"], moment: Self.at(1_800_000_100))
        _ = try await sale.receive(Self.delivery("feed", at: 1_800_000_200))
        let counted = try await sale.grants.receipts(from: Self.at(0), until: Self.at(2_000_000_000))
        #expect(counted.map(\.receipt.id) == ["in_1", "in_2"])
        #expect(counted.map(\.dependencies) == [["html"], ["json"]])
        #expect(try await Self.owed(Self.january, in: sale) == [250_000])
    }

    @Test(.hang) func `a payment without a list is divided when the list arrives and paid at the next run`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        _ = try await sale.receive(Self.delivery("invoice"))
        #expect(try await Self.owed(Self.january, in: sale).isEmpty)
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_802_000_000))
        #expect(try await Self.owed(Self.january, in: sale).isEmpty)
        let ledger = Ledger()
        let paid = try await Licensing.Sale.pay(Self.ada, to: "acct_1", in: Self.february, by: Self.pool, mode: .test, over: Self.payouts(ledger), in: sale)
        #expect(paid.map(\.payout.amount) == [250_000])
        #expect(try await Self.owed(Self.march, in: sale).isEmpty)
    }

    @Test(.hang) func `what a refund takes back beyond a period's income is carried to the next statement and payout`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        let refund = Licensing.Refund(id: "re_1", receipt: "in_1", amount: 605_000, currency: .eur, moment: Self.at(1_802_000_000), test: true)
        #expect(try await Licensing.Sale.refund(refund, in: sale))
        _ = try await sale.receive(Self.delivery("feed", at: 1_804_000_000))
        _ = try await sale.receive(Self.delivery("later", at: 1_807_000_000))
        func taken(_ period: Licensing.Payout.Period) async throws -> [Cardinal] {
            try await Licensing.Sale.refunds(for: Self.ada, from: period.from, until: period.until, by: Self.pool, mode: .test, in: sale).map(\.part.amount)
        }
        #expect(try await Self.owed(Self.january, in: sale) == [250_000])
        #expect(try await taken(Self.february) == [250_000])
        #expect(try await Self.owed(Self.february, in: sale).isEmpty)
        #expect(try await taken(Self.march) == [250_000])
        #expect(try await Self.owed(Self.march, in: sale).isEmpty)
        #expect(try await taken(Self.april) == [5_000])
        #expect(try await Self.owed(Self.april, in: sale) == [245_000])
        #expect(try await taken(Self.may).isEmpty)
    }

    @Test(.hang) func `a free grant puts nothing in the pool`() async throws {
        let sale = try await Self.sale(letters: Letters())
        let gift = Licensing.Grant(
            number: Licensing.Grant.number("RC", for: "gift_contribution_42"),
            licensee: "Maker B.V.",
            email: .init("maker@example.org"),
            plan: "contribution",
            term: .once,
            amount: 0,
            currency: .eur,
            since: Self.at(1_800_000_000),
            payment: "gift_contribution_42",
            subscription: nil,
            test: true
        )
        _ = try await sale.give(gift, at: Self.at(1_800_000_000))
        try await sale.grants.depends(payment: gift.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        #expect(try await sale.grants.receipts(from: Self.at(0), until: Self.at(2_000_000_000)).isEmpty)
        #expect(try await Self.owed(Self.january, in: sale).isEmpty)
    }

    @Test func `a statement reaches back no further than the first moment there is, and one that cannot be divided is unavailable`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("once"))
        try await sale.grants.depends(payment: "cs_test_once0001", dependencies: ["html"], moment: Self.at(1_800_000_000))
        func shares(_ years: Cardinal) async throws -> [Cardinal] {
            let spread = Licensing.Pool(percent: 50, packages: Self.pool.packages, years: years)
            return try await Licensing.Sale.statement(for: Self.ada, from: Self.at(.min), until: Self.at(2_000_000_000), by: spread, mode: .test, in: sale).map(\.part.amount)
        }
        #expect(try await shares(5) == [60_500, 60_500, 60_500, 60_500, 60_500])
        await #expect(throws: Licensing.Unavailable()) { try await shares(.max) }
    }

    @Test func `a refund that counts from the end of a period belongs to the next one`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        _ = try await sale.receive(Self.delivery("invoice"))
        let refund = Licensing.Refund(id: "re_1", receipt: "in_1", amount: 100_000, currency: .eur, moment: Self.at(1_800_000_500), test: true)
        #expect(try await Licensing.Sale.refund(refund, in: sale))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.january.until)
        func taken(_ period: Licensing.Payout.Period) async throws -> [Cardinal] {
            try await Licensing.Sale.refunds(for: Self.ada, from: period.from, until: period.until, by: Self.pool, mode: .test, in: sale).map(\.part.amount)
        }
        #expect(try await taken(Self.january).isEmpty)
        #expect(try await taken(Self.february) == [50_000])
    }

    @Test func `a licence paid once carries the fee of its payment, and waits for it while the checkout does not answer`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("intent"))
        #expect(try await sale.grants.receipts(from: Self.at(0), until: Self.at(2_000_000_000)).map(\.receipt.fee) == [5_000])
        await #expect(throws: Licensing.Sale.Failure.unavailable) { try await sale.receive(Self.delivery("unsettled")) }
        #expect(try await sale.grants.receipts(from: Self.at(0), until: Self.at(2_000_000_000)).count == 1)
    }

    @Test func `a refund of a payment that was never divided takes nothing from a creator`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        _ = try await sale.receive(Self.delivery("invoice"))
        let refund = Licensing.Refund(id: "re_1", receipt: "in_1", amount: 100_000, currency: .eur, moment: Self.at(1_800_000_500), test: true)
        #expect(try await Licensing.Sale.refund(refund, in: sale))
        #expect(try await Licensing.Sale.refunds(for: Self.ada, from: Self.january.from, until: Self.january.until, by: Self.pool, mode: .test, in: sale).isEmpty)
    }

    @Test func `income above any amount gives no payout, and leaves no refund to carry`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        for id in ["in_a", "in_b", "in_c"] {
            _ = try await sale.grants.received(
                receipt: .init(id: id, payment: nil, subscription: "sub_1", amount: Cardinal(UInt(Int.max)), tax: 0, currency: .eur, moment: Self.at(1_800_000_000), test: true)
            )
        }
        let whole = Licensing.Pool(percent: 100, packages: Self.pool.packages)
        await #expect(throws: Licensing.Unavailable()) { try await Licensing.Sale.payouts(for: Self.ada, in: Self.january, by: whole, mode: .test, in: sale) }
        let refund = Licensing.Refund(id: "re_1", receipt: "in_a", amount: 100, currency: .eur, moment: Self.at(1_800_000_500), test: true)
        #expect(try await Licensing.Sale.refund(refund, in: sale))
        await #expect(throws: Licensing.Unavailable()) {
            try await Licensing.Sale.refunds(for: Self.ada, from: Self.february.from, until: Self.february.until, by: whole, mode: .test, in: sale)
        }
    }

    @Test func `a refund after the years of four digits belongs to no period`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        let refund = Licensing.Refund(id: "re_1", receipt: "in_1", amount: 100_000, currency: .eur, moment: Self.at(253_402_300_800), test: true)
        #expect(try await Licensing.Sale.refund(refund, in: sale))
        await #expect(throws: Licensing.Unavailable()) {
            try await Licensing.Sale.refunds(for: Self.ada, from: Self.at(253_402_300_801), until: Self.at(253_402_300_900), by: Self.pool, mode: .test, in: sale)
        }
    }

    @Test func `nothing is paid to a creator who is owed nothing or whose account is not ready`() async throws {
        let sale = try await Self.sale(letters: Letters())
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        let ledger = Ledger()
        let unready = Self.payouts(ledger, ready: false)
        #expect(try await Licensing.Sale.pay(Self.grace, to: "acct_1", in: Self.january, by: Self.pool, mode: .test, over: unready, in: sale).isEmpty)
        await #expect(throws: Licensing.Payout.Failure.unready) {
            try await Licensing.Sale.pay(Self.ada, to: "acct_1", in: Self.january, by: Self.pool, mode: .test, over: unready, in: sale)
        }
        #expect(await ledger.paid.isEmpty)
    }

    @Test(arguments: [
        ("DROP TABLE \"rhythms\"", 0), ("DROP TABLE \"payouts\"", 0),
        ("CREATE TRIGGER \"full\" BEFORE INSERT ON \"payouts\" BEGIN SELECT RAISE(ABORT, 'full'); END", 1),
    ])
    func `a payout run stops where the store no longer answers`(fault: String, paid: Int) async throws {
        let database = try SQLite.Database()
        let sale = try await Self.sale(letters: Letters(), over: database)
        _ = try await sale.receive(Self.delivery("paid"))
        try await sale.grants.depends(payment: Self.payment, dependencies: ["html"], moment: Self.at(1_800_000_000))
        _ = try await sale.receive(Self.delivery("invoice"))
        try await database.spoil(with: fault)
        let ledger = Ledger()
        await #expect(throws: Licensing.Payout.Failure.unavailable(0)) {
            try await Licensing.Sale.pay(Self.ada, to: "acct_1", in: Self.january, by: Self.pool, mode: .test, over: Self.payouts(ledger), in: sale)
        }
        #expect(await ledger.paid.count == paid)
    }
}

extension `Licensing.Sale Tests` {
    @Test(.hang) func `a checkout refuses a delivery with another signature`() async {
        let delivery = `Licensing.Sale Tests`.delivery("paid", signature: "other")
        #expect(await Licensing.Laws.refuses(forged: delivery, checkout: `Licensing.Sale Tests`.checkout()))
    }

    @Test(.hang) func `the same payout paid twice is paid once`() async throws {
        let payouts = Licensing.Payouts(
            open: { _ throws(Licensing.Payout.Failure) in "acct_1" },
            onboard: { _ throws(Licensing.Payout.Failure) in "https://pay.example/onboard" },
            ready: { _ throws(Licensing.Payout.Failure) in true },
            pay: { input throws(Licensing.Payout.Failure) in "po_" + input.payout.key }
        )
        #expect(try await Licensing.Laws.pays(`Licensing.Grants Tests`.payout(), to: "acct_1", over: payouts))
    }
}
