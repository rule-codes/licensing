import Cardinal
import ISO_4217
import Licensing
import Testing
import Time

@Suite struct `Licensing.Checkout.closed Tests` {
    static let unavailable = Licensing.Checkout.Failure.unavailable(503)

    @Test func `a closed checkout refuses every call as unavailable`() async {
        let closed = Licensing.Checkout.closed
        let purchase = Licensing.Purchase(plan: "small", label: "Small", term: .yearly, amount: 1, currency: .eur, paid: "https://example.org/paid", left: "https://example.org/left")
        let delivery = Licensing.Checkout.Delivery(body: [], signature: nil, moment: Time.Instant(secondsSinceUnixEpoch: 0))
        await #expect(throws: Self.unavailable) { _ = try await closed.open(purchase: purchase) }
        await #expect(throws: Self.unavailable) { _ = try await closed.manage(customer: "cus_1", back: "https://example.org/") }
        await #expect(throws: Self.unavailable) { _ = try await closed.read(delivery: delivery) }
        await #expect(throws: Self.unavailable) { _ = try await closed.settlement(reference: .intent("pi_1")) }
    }
}
