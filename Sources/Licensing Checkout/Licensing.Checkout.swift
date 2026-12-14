public import HTTP
public import HTTP_Client
import HTTP_Client_Interface
import IETF_RFC_3986
import IETF_RFC_9110
public import Licensing
import Stripe
import Stripe_HTTP_Client

extension Licensing.Checkout {
    public static func stripe(
        key: Swift.String,
        secret: Swift.String,
        over client: HTTP.Client,
        version: Swift.String = "2025-03-31.basil",
        tolerance: Swift.Int = 300
    ) -> Self {
        let stripe = Self.api(key: key, version: version, over: client)
        return Self(
            open: { input throws(Failure) in
                guard let stripe, let create = Stripe.Checkout.Session.Create(input.purchase) else { throw .unavailable(0) }
                let session: Stripe.Checkout.Session
                do throws(Stripe.Failure) {
                    session = try await stripe.checkout.sessions.create(create, key: nil)
                } catch {
                    throw Failure(error)
                }
                return try Self.page(session.url)
            },
            manage: { input throws(Failure) in
                guard let stripe else { throw .unavailable(0) }
                return try await Self.portal(stripe, customer: input.customer, back: input.back)
            },
            read: { input throws(Failure) in
                try Event(input.delivery, secret: secret, tolerance: tolerance)
            }
        )
    }

    static let sale = "licensing-grant"

    static let company = "company"

    static let taxCode = "txcd_10202003"
}

extension Licensing.Checkout {
    static func api(key: Swift.String, version: Swift.String, over client: HTTP.Client) -> Stripe.API? {
        do throws(IETF.RFC.`9110`.Field.Error) {
            return Stripe.API(over: try Stripe.client(key: key, version: Stripe.Version(version), over: client))
        } catch {
            return nil
        }
    }

    static func address(_ text: Swift.String) -> IETF.RFC.`3986`.URI? {
        do throws(IETF.RFC.`3986`.Error) {
            return try IETF.RFC.`3986`.URI(text)
        } catch {
            return nil
        }
    }

    static func portal(_ stripe: Stripe.API, customer: Swift.String, back: Swift.String) async throws(Failure) -> Swift.String {
        guard let back = Self.address(back) else { throw .unavailable(0) }
        let portal: Stripe.Billing.Portal.Session
        do throws(Stripe.Failure) {
            portal = try await stripe.billing.portal.sessions.create(.init(customer: .init(customer), returnURL: back))
        } catch {
            throw Failure(error)
        }
        return try Self.page(portal.url)
    }

    static func event(_ delivery: Delivery, secret: Swift.String, tolerance: Swift.Int) throws(Failure) -> Stripe.Event {
        do throws(Stripe.Webhook.Failure) {
            try Stripe.Webhook.Signature(header: delivery.signature)
                .verify(delivery.body, secret: secret, at: Swift.Int64(delivery.moment), tolerance: Swift.Int64(tolerance))
        } catch {
            throw .forged
        }
        do throws(Stripe.Webhook.Failure) {
            return try Stripe.Event(delivery.body)
        } catch {
            throw .malformed
        }
    }

    static func page(_ address: IETF.RFC.`3986`.URI?) throws(Failure) -> Swift.String {
        guard let address, address.scheme?.value == "https" else { throw .malformed }
        return address.description
    }
}
