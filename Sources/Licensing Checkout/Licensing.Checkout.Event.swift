import JSON
import Licensing
import Stripe

extension Licensing.Checkout.Event {
    init(_ delivery: Licensing.Checkout.Delivery, secret: Swift.String, tolerance: Swift.Int) throws(Licensing.Checkout.Failure) {
        let event = try Licensing.Checkout.event(delivery, secret: secret, tolerance: tolerance)
        let object = event.data.object.json
        switch event.kind {
        case .completed, .succeeded:
            guard Swift.String(object["metadata"]["sale"] as JSON?) == Licensing.Checkout.sale else {
                self = .other
                return
            }
            self = try Self(paid: event)

        case .paid:
            let details = object["parent"]["subscription_details"]
            guard (Swift.String(details["subscription"] as JSON?) ?? Swift.String(object["subscription"] as JSON?)) != nil else {
                self = .other
                return
            }
            let marks = [details["metadata"]["sale"], object["subscription_details"]["metadata"]["sale"]].compactMap { Swift.String($0 as JSON?) }
            guard marks.contains(Licensing.Checkout.sale) else {
                self = .other
                return
            }
            self = try Self(received: event)

        case .deleted:
            guard Swift.String(object["metadata"]["sale"] as JSON?) == Licensing.Checkout.sale else {
                self = .other
                return
            }
            let subscription: Stripe.Subscription
            do throws(JSON.Error) {
                subscription = try event.object()
            } catch {
                throw .malformed
            }
            self = .ended(subscription: subscription.id.description)

        case .refunded, .disputed, nil:
            self = .other
        }
    }

    init(paid event: Stripe.Event) throws(Licensing.Checkout.Failure) {
        let session: Stripe.Checkout.Session
        do throws(JSON.Error) {
            session = try event.object()
        } catch {
            throw .malformed
        }
        guard session.paymentStatus == .paid || session.paymentStatus == .waived else {
            self = .other
            return
        }
        guard let email = session.customerDetails?.email,
            let plan = session.metadata?["plan"],
            let term = session.metadata?["term"].flatMap(Licensing.Grant.Term.init(rawValue:)),
            let amount = session.amountTotal,
            let currency = session.currency
        else { throw .malformed }
        let company = session.customFields.first { $0.key == Licensing.Checkout.company }?.text?.value
        self = .paid(
            .init(
                payment: session.id.description,
                licensee: [company, session.customerDetails?.name].compactMap { $0 }.first { !$0.isEmpty } ?? email,
                email: email,
                plan: plan,
                term: term,
                amount: Swift.Int(amount),
                tax: Swift.Int(session.totalDetails?.amountTax ?? 0),
                currency: currency.rawValue,
                subscription: session.subscription?.id.description,
                test: !event.livemode,
                holder: session.metadata?["holder"],
                customer: session.customer?.id.description
            )
        )
    }

    init(received event: Stripe.Event) throws(Licensing.Checkout.Failure) {
        let invoice: Stripe.Invoice
        do throws(JSON.Error) {
            invoice = try event.object()
        } catch {
            throw .malformed
        }
        guard let subscription = invoice.parent?.subscriptionDetails?.subscription ?? invoice.subscription else { throw .malformed }
        self = .received(
            id: invoice.id.description,
            subscription: subscription.id.description,
            amount: Swift.Int(invoice.amountPaid),
            tax: Swift.Int(Swift.max(0, invoice.amountPaid - (invoice.totalExcludingTax ?? invoice.amountPaid))),
            currency: invoice.currency.rawValue,
            test: !event.livemode
        )
    }
}
