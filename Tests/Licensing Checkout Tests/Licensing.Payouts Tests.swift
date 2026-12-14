import HTTP
import Licensing
import Licensing_Checkout
import Licensing_Sale
import Stripe
import Stripe_Test_Support
import Testing

@Suite struct `Licensing.Payouts Tests` {
    static let ready = Stripe.Account(id: "acct_ready", email: "ada@example.com", payable: true, submitted: true)
    static let unready = Stripe.Account(id: "acct_new", email: "ada@example.com", payable: false, submitted: false)

    static var payouts: Licensing.Payouts {
        .stripe(Stripe.API(sending: Stripe.API.served(.holding([], accounts: [ready, unready]))))
    }

    @Test func `a creator's account is opened, onboarded on Stripe's page, and ready once it can be paid`() async throws {
        let payouts = Self.payouts
        #expect(try await payouts.open(creator: "ada", email: "ada@example.com") == "acct_test_creator-ada")
        #expect(
            try await payouts.onboard(account: "acct_new", back: "https://rule.codes/creator", again: "https://rule.codes/creator/again")
                == "https://connect.stripe.com/setup/e/acct_new"
        )
        await #expect(throws: Licensing.Payout.Failure.malformed) {
            try await payouts.onboard(account: "acct_new", back: "not an address", again: "https://rule.codes/creator/again")
        }
        #expect(try await payouts.ready(account: "acct_ready"))
        #expect(try await payouts.ready(account: "acct_new") == false)
        await #expect(throws: Licensing.Payout.Failure.unavailable(404)) { try await payouts.ready(account: "acct_none") }
    }

    @Test func `a month's share is paid once the account is ready, as one transfer per currency under the payout's key`() async throws {
        let sale = try await `Licensing.Sale Tests`.sale(letters: .init())
        guard case .granted(let yearly) = try await sale.receive(`Licensing.Sale Tests`.delivery(`Licensing.Sale Tests`.completed())) else {
            Issue.record("no licence")
            return
        }
        try await sale.grants.depends(payment: yearly.payment, dependencies: ["html", "json"])
        let invoice = """
            {"id":"evt_2","type":"invoice.paid","created":1800000000,"livemode":false,"data":{"object":{"id":"in_1","amount_paid":605000,"total_excluding_tax":500000,"currency":"eur",\
            "parent":{"subscription_details":{"subscription":"sub_1","metadata":{"sale":"licensing-grant"}}}}}}
            """
        #expect(try await sale.receive(`Licensing.Sale Tests`.delivery(invoice)) == .received(true))

        let pool = Licensing.Pool(percent: 50, packages: [.init(name: "html", weight: 3, creators: ["ada"]), .init(name: "json", creators: ["grace"])])
        let january = try Licensing.Payout.Period.month(of: 1_800_000_000)
        let owed = try await Licensing.Sale.payouts(for: "ada", in: january, by: pool, test: true, in: sale)
        #expect(owed.map(\.amount) == [187_500])
        #expect(owed.map(\.currency) == ["eur"])
        #expect(try await Licensing.Sale.payouts(for: "ada", in: try january.previous, by: pool, test: true, in: sale).isEmpty)

        await #expect(throws: Licensing.Payout.Failure.unready) {
            try await Licensing.Sale.pay("ada", to: "acct_new", in: january, by: pool, test: true, over: Self.payouts, in: sale)
        }
        let paid = try await Licensing.Sale.pay("ada", to: "acct_ready", in: january, by: pool, test: true, over: Self.payouts, in: sale)
        #expect(paid == [.init(payout: owed[0], reference: "tr_test_payout-ada-1798761600-1801440000-eur-test")])
        #expect(try await Licensing.Sale.pay("linus", to: "acct_new", in: january, by: pool, test: true, over: Self.payouts, in: sale).isEmpty)
    }
}
