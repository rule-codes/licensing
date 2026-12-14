import Byte
import HTTP
import HTTP_Client
import IETF_RFC_9110
import Licensing
import Licensing_Checkout
import Licensing_Sale
import Licensing_Schema
import Licensing_Store
import SQLite
import Stripe
import Testing

@Suite struct `Licensing.Sale Tests` {
    static let secret = "whsec_invented"

    actor Letters {
        var sent: [Licensing.Grant] = []
        var failing = false
        func send(_ grant: Licensing.Grant) throws(Licensing.Unavailable) {
            if failing { throw Licensing.Unavailable() }
            sent.append(grant)
        }
        func fail(_ failing: Bool) { self.failing = failing }
    }

    static func sale(letters: Letters, stripe: HTTP.Client = .answered { _ in .init(status: .serviceUnavailable, headers: [], content: []) }) async throws -> Licensing.Sale {
        let database = try SQLite.Database()
        try await Licensing_Schema.migrate(database)
        return Licensing.Sale(
            grants: Licensing.Grants(database),
            checkout: .stripe(key: "sk_test_invented", secret: secret, over: stripe),
            prefix: "RC",
            letter: { grant throws(Licensing.Unavailable) in try await letters.send(grant) }
        )
    }

    static func delivery(_ body: String, at moment: Int = 1_800_000_000, signedWith secret: String = secret) -> Licensing.Checkout.Delivery {
        let bytes = Array(body.utf8)
        return .init(body: bytes, signature: Stripe.Webhook.Signature(of: bytes, stamp: String(moment), secret: secret).description, moment: moment)
    }

    static func completed(_ id: String = "cs_test_a1B2c3D4e5F6g7H8", subscription: String? = "sub_1", status: String = "paid", sale: String = "licensing-grant") -> String {
        """
        {"id":"evt_1","type":"checkout.session.completed","created":1800000000,"livemode":false,"data":{"object":{"id":"\(id)","created":1800000000,"mode":"payment","livemode":false,"payment_status":"\(status)",\
        "amount_total":605000,"currency":"eur","subscription":\(subscription.map { "\"\($0)\"" } ?? "null"),\
        "customer_details":{"email":"buyer@example.com","name":"A. Buyer"},\
        "custom_fields":[{"key":"company","text":{"value":"Example B.V."}}],\
        "metadata":{"sale":"\(sale)","plan":"small","term":"\(subscription == nil ? "once" : "yearly")"}}}}
        """
    }

    @Test func `a confirmed payment gives one licence and one letter, however often it is reported`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        let first = try await sale.receive(Self.delivery(Self.completed()))
        guard case .granted(let grant) = first else {
            Issue.record("\(first)")
            return
        }
        #expect(grant.number == "RC-E5F6G7H8")
        #expect(grant.licensee == "Example B.V.")
        #expect(grant.email == "buyer@example.com")
        #expect(grant.plan == "small")
        #expect(grant.term == .yearly)
        #expect(grant.amount == 605_000)
        #expect(grant.test)
        #expect(try await sale.grants.grant(payment: "cs_test_a1B2c3D4e5F6g7H8") == grant)
        let again = try await sale.receive(Self.delivery(Self.completed(), at: 1_800_000_100))
        #expect(again == .known(grant))
        #expect(
            await letters.sent == [
                Licensing.Grant(
                    number: grant.number,
                    licensee: grant.licensee,
                    email: grant.email,
                    plan: "small",
                    term: .yearly,
                    amount: 605_000,
                    currency: "eur",
                    since: 1_800_000_000,
                    payment: grant.payment,
                    subscription: "sub_1",
                    test: true
                )
            ]
        )
    }

    @Test func `a letter that failed goes out when the payment is reported again`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        await letters.fail(true)
        await #expect(throws: Licensing.Sale.Failure.unavailable) { try await sale.receive(Self.delivery(Self.completed())) }
        #expect(try await sale.grants.grant(payment: "cs_test_a1B2c3D4e5F6g7H8")?.mailed == nil)
        await letters.fail(false)
        guard case .granted = try await sale.receive(Self.delivery(Self.completed())) else {
            Issue.record("not granted")
            return
        }
        #expect(await letters.sent.count == 1)
    }

    @Test func `a session with nothing to pay is granted`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        guard case .granted = try await sale.receive(Self.delivery(Self.completed(status: "no_payment_required"))) else {
            Issue.record("not granted")
            return
        }
    }

    @Test func `a report that is not signed, is stale, is unpaid or is another sale's gives nothing`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        await #expect(throws: Licensing.Sale.Failure.forged) { try await sale.receive(Self.delivery(Self.completed(), signedWith: "whsec_other")) }
        await #expect(throws: Licensing.Sale.Failure.forged) {
            try await sale.receive(.init(body: Array(Self.completed().utf8), signature: nil, moment: 1_800_000_000))
        }
        let late = Self.delivery(Self.completed())
        await #expect(throws: Licensing.Sale.Failure.forged) { try await sale.receive(.init(body: late.body, signature: late.signature, moment: late.moment + 301)) }
        #expect(try await sale.receive(Self.delivery(Self.completed(status: "unpaid"))) == .ignored)
        #expect(try await sale.receive(Self.delivery(Self.completed(sale: "another"))) == .ignored)
        #expect(try await sale.receive(Self.delivery(#"{"id":"evt_3","type":"invoice.paid","created":1800000000,"livemode":false,"data":{"object":{}}}"#)) == .ignored)
        await #expect(throws: Licensing.Sale.Failure.malformed) { try await sale.receive(Self.delivery("not json")) }
        #expect(await letters.sent.isEmpty)
        #expect(try await sale.grants.grant(payment: "cs_test_a1B2c3D4e5F6g7H8") == nil)
    }

    @Test func `a renewal that ends ends its licence, and a licence paid once has none`() async throws {
        let letters = Letters()
        let sale = try await Self.sale(letters: letters)
        _ = try await sale.receive(Self.delivery(Self.completed()))
        _ = try await sale.receive(Self.delivery(Self.completed("cs_test_once0001", subscription: nil)))
        #expect(try await sale.grants.grant(payment: "cs_test_once0001")?.term == .once)
        let deleted = #"{"id":"evt_4","type":"customer.subscription.deleted","created":1800000000,"livemode":false,"data":{"object":{"id":"sub_1","metadata":{"sale":"licensing-grant"}}}}"#
        #expect(try await sale.receive(Self.delivery(deleted, at: 1_800_000_500)) == .ended(1))
        #expect(try await sale.receive(Self.delivery(deleted, at: 1_800_000_600)) == .ended(0))
        #expect(try await sale.grants.grant(payment: "cs_test_a1B2c3D4e5F6g7H8")?.ended == 1_800_000_500)
        #expect(try await sale.grants.grant(payment: "cs_test_once0001")?.ended == nil)
    }

    @Test func `the payment page is asked of Stripe with the purchase's own price`() async throws {
        actor Asked {
            var body = ""
            var authorization: String?
            func note(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) {
                body = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
                authorization = request.headers[.authorization].first?.rawValue
            }
        }
        let asked = Asked()
        let stripe = HTTP.Client.answered { request in
            await asked.note(request)
            return .init(
                status: .ok,
                headers: [],
                content: [Byte](utf8: #"{"id":"cs_test_1","created":1800000000,"livemode":false,"mode":"subscription","status":"open","url":"https://checkout.stripe.com/c/pay/cs_test_1"}"#)
            )
        }
        let sale = try await Self.sale(letters: Letters(), stripe: stripe)
        let purchase = Licensing.Purchase(
            plan: "small",
            label: "Licence, small company",
            term: .yearly,
            amount: 500_000,
            currency: "EUR",
            paid: "https://rule.codes/licence/thanks?payment=",
            left: "https://rule.codes/licence"
        )
        #expect(try await sale.checkout.open(purchase: purchase) == "https://checkout.stripe.com/c/pay/cs_test_1")
        let body = await asked.body
        #expect(await asked.authorization == "Bearer sk_test_invented")
        for part in [
            "mode=subscription", "line_items%5B0%5D%5Bprice_data%5D%5Bunit_amount%5D=500000", "line_items%5B0%5D%5Bprice_data%5D%5Bcurrency%5D=eur",
            "line_items%5B0%5D%5Bprice_data%5D%5Brecurring%5D%5Binterval%5D=year", "metadata%5Bplan%5D=small", "metadata%5Bterm%5D=yearly",
            "success_url=https%3A%2F%2Frule.codes%2Flicence%2Fthanks%3Fpayment%3D%7BCHECKOUT_SESSION_ID%7D",
        ] {
            #expect(body.contains(part), "\(part)")
        }
        let failing = try await Self.sale(letters: Letters())
        await #expect(throws: Licensing.Checkout.Failure.unavailable(503)) { try await failing.checkout.open(purchase: purchase) }
    }

    @Test func `a purchase by an account gives that account the licence, and its customer reaches the portal`() async throws {
        actor Asked {
            var bodies: [String: String] = [:]
            func note(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) {
                bodies[request.target.reference ?? ""] = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
            }
        }
        let asked = Asked()
        let stripe = HTTP.Client.answered { request in
            await asked.note(request)
            return .init(status: .ok, headers: [], content: [Byte](utf8: #"{"id":"bps_1","created":1800000000,"livemode":false,"mode":"payment","url":"https://billing.stripe.com/p/session/test_1"}"#))
        }
        let sale = try await Self.sale(letters: Letters(), stripe: stripe)
        let purchase = Licensing.Purchase(
            plan: "small",
            label: "Licence, small company",
            term: .once,
            amount: 2_500_000,
            currency: "EUR",
            paid: "https://rule.codes/licence/thanks?payment=",
            left: "https://rule.codes/licence",
            holder: "buyer@example.com"
        )
        _ = try await sale.checkout.open(purchase: purchase)
        let opened = await asked.bodies.values.joined()
        #expect(opened.contains("metadata%5Bholder%5D=buyer%40example.com"))
        #expect(!opened.contains("customer_email"))
        #expect(opened.contains("managed_payments%5Benabled%5D=true"))
        #expect(opened.contains("product_data%5D%5Btax_code%5D=txcd_10202003"))
        #expect(!opened.contains("tax_id_collection") && !opened.contains("invoice_creation"))

        let report = Self.completed().replacing(#""metadata":{"#, with: #""customer":"cus_1","metadata":{"holder":"buyer@example.com","#)
        guard case .granted(let grant) = try await sale.receive(Self.delivery(report)) else {
            Issue.record("not granted")
            return
        }
        #expect(grant.holder == "buyer@example.com")
        #expect(grant.customer == "cus_1")
        #expect(try await sale.grants.held(holder: "buyer@example.com").map(\.number) == [grant.number])
        #expect(try await sale.grants.held(holder: "other@example.com").isEmpty)

        #expect(try await sale.checkout.manage(customer: "cus_1", back: "https://rule.codes/account") == "https://billing.stripe.com/p/session/test_1")
        let managed = await asked.bodies.values.joined()
        #expect(managed.contains("customer=cus_1&return_url=https%3A%2F%2Frule.codes%2Faccount"))
    }

    @Test func `money received is noted once, for a renewal and for a licence paid once, and a statement divides it`() async throws {
        let sale = try await Self.sale(letters: Letters())
        guard case .granted(let yearly) = try await sale.receive(Self.delivery(Self.completed())) else {
            Issue.record("no licence")
            return
        }
        try await sale.grants.depends(payment: yearly.payment, dependencies: ["html", "json"])
        func paid(_ sale: String) -> String {
            """
            {"id":"evt_2","type":"invoice.paid","created":1800000000,"livemode":false,"data":{"object":{"id":"in_1","amount_paid":605000,"total_excluding_tax":500000,"currency":"eur",\
            "parent":{"subscription_details":{"subscription":"sub_1","metadata":{"sale":"\(sale)"}}}}}}
            """
        }
        let invoice = paid("licensing-grant")
        #expect(try await sale.receive(Self.delivery(invoice)) == .received(true))
        #expect(try await sale.receive(Self.delivery(invoice)) == .received(false))
        let foreign = paid("another")
        #expect(try await sale.receive(Self.delivery(foreign)) == .ignored)
        _ = try await sale.receive(Self.delivery(Self.completed("cs_test_once0001", subscription: nil), at: 1_800_000_100))

        let counted = try await sale.grants.receipts(from: 0, until: 2_000_000_000)
        #expect(counted.map(\.receipt.id) == ["in_1", "cs_test_once0001"])
        #expect(counted.map(\.receipt.net) == [500_000, 605_000])
        #expect(counted.map(\.dependencies) == [["html", "json"], []])

        let pool = Licensing.Pool(percent: 50, packages: [.init(name: "html", weight: 3, creators: ["ada"]), .init(name: "json", creators: ["grace"])])
        let lines = try await Licensing.Sale.statement(for: "ada", from: 0, until: 2_000_000_000, by: pool, test: true, in: sale)
        #expect(lines == [.init(receipt: "in_1", currency: "eur", part: .init(package: "html", creator: "ada", amount: 187_500))])
        #expect(try await Licensing.Sale.statement(for: "ada", from: 0, until: 2_000_000_000, by: pool, in: sale).isEmpty)

        try await sale.grants.depends(payment: "cs_test_once0001", dependencies: ["html"])
        let spread = Licensing.Pool(percent: 50, packages: pool.packages, years: 5)
        let year = 365 * 86_400
        let first = try await Licensing.Sale.statement(for: "ada", from: 1_800_000_100, until: 1_800_000_100 + year, by: spread, test: true, in: sale)
        #expect(first.map(\.part.amount) == [60_500])
        let third = try await Licensing.Sale.statement(for: "ada", from: 1_800_000_100 + 2 * year, until: 1_800_000_100 + 3 * year, by: spread, test: true, in: sale)
        #expect(third.map(\.part.amount) == [60_500])
        let sixth = try await Licensing.Sale.statement(for: "ada", from: 1_800_000_100 + 5 * year, until: 1_800_000_100 + 6 * year, by: spread, test: true, in: sale)
        #expect(sixth.isEmpty)
    }
}
