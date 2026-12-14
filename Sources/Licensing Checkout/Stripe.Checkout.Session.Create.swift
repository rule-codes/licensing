import Licensing
import Stripe

extension Stripe.Checkout.Session.Create {
    init?(_ purchase: Licensing.Purchase) {
        guard let currency = Stripe.Currency(rawValue: purchase.currency),
            let paid = Licensing.Checkout.address(purchase.paid),
            let left = Licensing.Checkout.address(purchase.left)
        else { return nil }
        var metadata = ["sale": Licensing.Checkout.sale, "plan": purchase.plan, "term": purchase.term.rawValue]
        metadata["holder"] = purchase.holder
        let yearly = purchase.term == .yearly
        self.init(
            mode: yearly ? .subscription : .payment,
            successURL: .init(sessionAfter: paid),
            cancelURL: left,
            lineItems: [
                .init(
                    priceData: .init(
                        currency: currency,
                        unitAmount: Swift.Int64(purchase.amount),
                        productData: .init(name: purchase.label, taxCode: Licensing.Checkout.taxCode),
                        recurring: yearly ? .init(interval: .year) : nil
                    ),
                    quantity: 1
                )
            ],
            metadata: metadata,
            billingAddressCollection: .required,
            customFields: [
                .init(key: Licensing.Checkout.company, label: .init(type: .custom, custom: "Company (legal entity)"), type: .text)
            ],
            subscriptionData: yearly ? .init(metadata: ["sale": Licensing.Checkout.sale]) : nil,
            customerCreation: yearly ? nil : .always,
            managedPayments: .init(enabled: true)
        )
    }
}

extension Stripe.Checkout.Session.Create {
    init?(_ offer: Licensing.Subscription.Offer) {
        guard let paid = Licensing.Checkout.address(offer.paid), let left = Licensing.Checkout.address(offer.left) else { return nil }
        let metadata = ["sale": Licensing.Meter.sale, "holder": offer.holder, "price": offer.price]
        self.init(
            mode: .subscription,
            successURL: .init(paid),
            cancelURL: left,
            lineItems: [.init(price: .init(offer.price))],
            metadata: metadata,
            billingAddressCollection: .required,
            subscriptionData: .init(metadata: metadata),
            managedPayments: .init(enabled: true)
        )
    }
}
