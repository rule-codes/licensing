import HTTP_Router
import Interface
import Interface_Test_Support
import Licensing
import Licensing_Checkout
import Licensing_Sale
import Licensing_Schema
import Licensing_Store
import SQLite
import Stripe
import Stripe_Test_Support
import Testing
import Time

@Suite struct `Licensing.Metering Tests` {
    static let secret = "whsec_invented"
    static let day = Licensing.Usage.Day(containing: at(1_800_000_000))

    static func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }

    actor Acts {
        var started: [Swift.String] = []
        var ended: [Swift.String] = []
        var failing = false
        func start(_ subscription: Licensing.Subscription) throws(Licensing.Unavailable) {
            if failing { throw Licensing.Unavailable() }
            started.append(subscription.id)
        }
        func end(_ subscription: Licensing.Subscription) throws(Licensing.Unavailable) {
            if failing { throw Licensing.Unavailable() }
            ended.append(subscription.id)
        }
        func fail(_ failing: Bool) { self.failing = failing }
    }

    static func metering(acts: Acts = Acts(), stripe: Stripe.API = .holding([])) async throws -> (Licensing.Metering, Interface.Recording<Stripe.API.Call>) {
        let database = try SQLite.Database()
        try await Licensing_Schema.migrate(database)
        let recording = Interface.Recording<Stripe.API.Call>()
        let metering = Licensing.Metering(
            subscriptions: Licensing.Subscriptions(database),
            meter: .stripe(Stripe.API(answering: Interface.Recorded(stripe, in: recording)), secret: secret),
            price: "price_1",
            event: "units",
            started: { subscription throws(Licensing.Unavailable) in try await acts.start(subscription) },
            ended: { subscription throws(Licensing.Unavailable) in try await acts.end(subscription) }
        )
        return (metering, recording)
    }

    static func delivery(_ body: String, at moment: Int = 1_800_000_000) -> Licensing.Checkout.Delivery {
        let bytes = Array(body.utf8)
        return .init(body: bytes, signature: Stripe.Webhook.Signature(of: bytes, stamp: String(moment), secret: secret).description, moment: moment)
    }

    static func completed(_ subscription: String = "sub_1", holder: String = "account-7", sale: String = "licensing-meter", status: String = "no_payment_required") -> String {
        """
        {"id":"evt_1","type":"checkout.session.completed","created":1800000000,"livemode":false,"data":{"object":{"id":"cs_test_1","created":1800000000,\
        "mode":"subscription","livemode":false,"payment_status":"\(status)","amount_total":0,"currency":"eur","subscription":"\(subscription)","customer":"cus_1",\
        "customer_details":{"email":"buyer@example.com","name":"A. Buyer"},"metadata":{"sale":"\(sale)","holder":"\(holder)","price":"price_1"}}}}
        """
    }

    static func deleted(_ subscription: String = "sub_1", sale: String = "licensing-meter") -> String {
        """
        {"id":"evt_2","type":"customer.subscription.deleted","created":1800000000,"livemode":false,"data":{"object":{"id":"\(subscription)","customer":"cus_1",\
        "status":"canceled","metadata":{"sale":"\(sale)","holder":"account-7","price":"price_1"}}}}
        """
    }

    static func events(_ recording: Interface.Recording<Stripe.API.Call>) -> [Stripe.Billing.Meter.Event.Create] {
        recording.calls.compactMap { call in
            guard case .billing(.meter(.events(.create(let input)))) = call else { return nil }
            return input.event
        }
    }

    @Test func `the page to subscribe is a Managed Payments session for the metered price, without a quantity, marked with the account`() async throws {
        let (metering, recording) = try await Self.metering()
        let page = try await metering.open(holder: "account-7", paid: "https://example.com/subscribed", left: "https://example.com/account")
        #expect(page == "https://checkout.stripe.com/c/pay/cs_test_1")
        guard case .checkout(.sessions(.create(let input))) = try #require(recording.calls.first) else {
            Issue.record("\(recording.calls)")
            return
        }
        #expect(input.session.mode == .subscription)
        #expect(input.session.lineItems == [.init(price: "price_1")])
        #expect(input.session.metadata == ["sale": "licensing-meter", "holder": "account-7", "price": "price_1"])
        #expect(input.session.subscriptionData == .init(metadata: input.session.metadata))
        #expect(input.session.managedPayments == .init(enabled: true))
        #expect(input.session.taxIDCollection == nil)
        #expect(input.session.cancelURL?.description == "https://example.com/account")

        _ = try await metering.receive(Self.delivery(Self.completed()))
        await #expect(throws: Licensing.Metering.Failure.subscribed) {
            try await metering.open(holder: "account-7", paid: "https://example.com/subscribed", left: "https://example.com/account")
        }
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.open(holder: "account-8", paid: "no address", left: "") }
    }

    @Test func `a start is acted on once however often it is reported, and an act that failed runs again`() async throws {
        let acts = Acts()
        let (metering, _) = try await Self.metering(acts: acts)
        #expect(try await metering.running(holder: "account-7") == nil)
        await acts.fail(true)
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.receive(Self.delivery(Self.completed())) }
        await acts.fail(false)
        let expected = Licensing.Subscription(id: "sub_1", holder: "account-7", customer: "cus_1", price: "price_1", since: Self.at(1_800_000_000), test: true, opened: Self.at(1_800_000_050))
        #expect(try await metering.receive(Self.delivery(Self.completed(), at: 1_800_000_050)) == .started(expected))
        #expect(try await metering.receive(Self.delivery(Self.completed(), at: 1_800_000_100)) == .known(expected))
        #expect(await acts.started == ["sub_1"])
        #expect(try await metering.running(holder: "account-7") == expected)
        #expect(try await metering.running(holder: "account-8") == nil)
    }

    @Test func `an end is acted on once, the account has no running subscription after it, and a late start starts nothing`() async throws {
        let acts = Acts()
        let (metering, _) = try await Self.metering(acts: acts)
        _ = try await metering.receive(Self.delivery(Self.completed()))
        guard case .ended(let ended) = try await metering.receive(Self.delivery(Self.deleted(), at: 1_800_000_500)) else {
            Issue.record("not ended")
            return
        }
        #expect(ended.until == Self.at(1_800_000_500))
        #expect(ended.closed == Self.at(1_800_000_500))
        #expect(try await metering.receive(Self.delivery(Self.deleted(), at: 1_800_000_600)) == .known(ended))
        #expect(try await metering.running(holder: "account-7") == nil)

        guard case .ended = try await metering.receive(Self.delivery(Self.deleted("sub_2"), at: 1_800_000_700)) else {
            Issue.record("an end before its start is not kept")
            return
        }
        guard case .known = try await metering.receive(Self.delivery(Self.completed("sub_2"), at: 1_800_000_800)) else {
            Issue.record("a start after its end started")
            return
        }
        #expect(await acts.started == ["sub_1"])
        #expect(await acts.ended == ["sub_1", "sub_2"])
        #expect(try await metering.open(holder: "account-7", paid: "https://example.com/a", left: "https://example.com/b").hasPrefix("https://"))
    }

    @Test func `a report that is forged, unpaid or another sale's changes nothing`() async throws {
        let acts = Acts()
        let (metering, _) = try await Self.metering(acts: acts)
        let forged = Self.delivery(Self.completed())
        await #expect(throws: Licensing.Metering.Failure.forged) { try await metering.receive(.init(body: forged.body, signature: nil, moment: forged.moment)) }
        #expect(try await metering.receive(Self.delivery(Self.completed(sale: "licensing-grant"))) == .ignored)
        #expect(try await metering.receive(Self.delivery(Self.deleted(sale: "licensing-grant"))) == .ignored)
        #expect(try await metering.receive(Self.delivery(Self.completed(status: "unpaid"))) == .ignored)
        await #expect(throws: Licensing.Metering.Failure.malformed) {
            try await metering.receive(Self.delivery(Self.completed().replacing(#""customer":"cus_1","#, with: "")))
        }
        #expect(await acts.started.isEmpty)
        #expect(try await metering.running(holder: "account-7") == nil)
    }

    @Test func `the units of an account over a day reach Stripe once, with the first units reported`() async throws {
        let (metering, recording) = try await Self.metering()
        let usage = Licensing.Usage(holder: "account-7", day: Self.day, units: 42)
        await #expect(throws: Licensing.Metering.Failure.unsubscribed) { try await metering.report(usage, at: Self.at(1_800_090_000)) }
        _ = try await metering.receive(Self.delivery(Self.completed()))

        #expect(try await metering.report(usage, at: Self.at(1_800_090_000)))
        #expect(try await metering.report(usage, at: Self.at(1_800_090_100)) == false)
        #expect(try await metering.report(.init(holder: "account-7", day: Self.day, units: 50), at: Self.at(1_800_200_000)) == false)
        #expect(
            Self.events(recording) == [
                .init(name: "units", payload: ["stripe_customer_id": "cus_1", "value": "42"], identifier: .init("sub_1-\(Self.day.number)"), timestamp: 1_800_090_000)
            ]
        )

        let next = Licensing.Usage.Day(containing: Self.at(1_800_000_000 + 86_400))
        #expect(try await metering.report(.init(holder: "account-7", day: next, units: 0), at: Self.at(1_800_180_000)))
        #expect(try await metering.report(.init(holder: "account-7", day: next, units: 9), at: Self.at(1_800_180_100)) == false)
        #expect(Self.events(recording).count == 1)
    }

    @Test func `a day Stripe did not take is sent again under the same identifier, with the units first reported`() async throws {
        let down = Stripe.API(sending: { _ in HTTP.Router.Response(status: .serviceUnavailable) })
        var stripe = Stripe.API.holding([])
        stripe.billing.meter = down.billing.meter
        let database = try SQLite.Database()
        try await Licensing_Schema.migrate(database)
        let subscriptions = Licensing.Subscriptions(database)
        let recording = Interface.Recording<Stripe.API.Call>()
        func metering(_ stripe: Stripe.API) -> Licensing.Metering {
            Licensing.Metering(
                subscriptions: subscriptions,
                meter: .stripe(Stripe.API(answering: Interface.Recorded(stripe, in: recording)), secret: Self.secret),
                price: "price_1",
                event: "units",
                started: { _ throws(Licensing.Unavailable) in },
                ended: { _ throws(Licensing.Unavailable) in }
            )
        }
        _ = try await metering(stripe).receive(Self.delivery(Self.completed()))
        await #expect(throws: Licensing.Metering.Failure.unavailable) {
            try await metering(stripe).report(.init(holder: "account-7", day: Self.day, units: 42), at: Self.at(1_800_090_000))
        }
        #expect(try await metering(.holding([])).report(.init(holder: "account-7", day: Self.day, units: 43), at: Self.at(1_800_090_500)))
        let events = Self.events(recording)
        #expect(events.map(\.identifier?.description) == ["sub_1-\(Self.day.number)", "sub_1-\(Self.day.number)"])
        #expect(events.map(\.payload["value"]) == ["42", "42"])
    }

    @Test func `the customer of an account's newest subscription reaches the portal`() async throws {
        let (metering, recording) = try await Self.metering()
        await #expect(throws: Licensing.Metering.Failure.unsubscribed) { try await metering.manage(holder: "account-7", back: "https://example.com/account") }
        _ = try await metering.receive(Self.delivery(Self.completed()))
        #expect(try await metering.manage(holder: "account-7", back: "https://example.com/account") == "https://billing.stripe.com/p/session/test_1")
        #expect(recording.calls.last == .billing(.portal(.sessions(.create(.init(customer: "cus_1", returnURL: try .init("https://example.com/account")))))))
    }
}
