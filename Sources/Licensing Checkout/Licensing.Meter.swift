public import HTTP
public import HTTP_Client
import JSON
public import Licensing
public import Stripe
import Time

extension Licensing.Meter {
    public static func stripe(_ stripe: Stripe.API, secret: Swift.String) -> Self {
        Self(
            open: { input throws(Licensing.Checkout.Failure) in
                guard let create = Stripe.Checkout.Session.Create(input.offer) else { throw .unavailable(0) }
                let session: Stripe.Checkout.Session
                do throws(Stripe.Failure) {
                    session = try await stripe.checkout.sessions.create(create, key: nil)
                } catch {
                    throw Licensing.Checkout.Failure(error)
                }
                return try Licensing.Checkout.page(session.url)
            },
            report: { input throws(Licensing.Checkout.Failure) in
                let reading = input.reading
                let event = Stripe.Billing.Meter.Event.Create(
                    name: reading.event,
                    payload: [Self.customer: reading.customer, Self.value: "\(Swift.Int(clamping: reading.units))"],
                    identifier: .init(reading.identifier),
                    timestamp: reading.moment.seconds
                )
                do throws(Stripe.Failure) {
                    _ = try await stripe.billing.meter.events.create(event, key: .init(reading.identifier))
                } catch {
                    throw Licensing.Checkout.Failure(error)
                }
            },
            manage: { input throws(Licensing.Checkout.Failure) in
                try await Licensing.Checkout.portal(stripe, customer: input.customer, back: input.back)
            },
            read: { input throws(Licensing.Checkout.Failure) in
                try Event(input.delivery, secret: secret, tolerance: Self.tolerance)
            }
        )
    }

    public static func stripe(
        key: Swift.String,
        secret: Swift.String,
        over client: HTTP.Client,
        version: Stripe.Version = "2025-03-31.basil"
    ) -> Self {
        guard let stripe = Licensing.Checkout.api(key: key, version: version.description, over: client) else {
            return Self(
                open: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(0) },
                report: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(0) },
                manage: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(0) },
                read: { input throws(Licensing.Checkout.Failure) in try Event(input.delivery, secret: secret, tolerance: Self.tolerance) }
            )
        }
        return Self.stripe(stripe, secret: secret)
    }

    static let tolerance = 300

    static let sale = "licensing-meter"

    static let customer = "stripe_customer_id"

    static let value = "value"
}
