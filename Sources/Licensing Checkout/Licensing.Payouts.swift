public import HTTP
public import HTTP_Client
public import Licensing
public import Stripe

extension Licensing.Payouts {
    public static func stripe(_ stripe: Stripe.API) -> Self {
        Self(
            open: { input throws(Licensing.Payout.Failure) in
                let create = Stripe.Account.Create(email: input.email, metadata: [Self.creator: input.creator])
                do throws(Stripe.Failure) {
                    return try await stripe.connect.accounts.create(create, key: .init("creator-" + input.creator)).id.description
                } catch {
                    throw Licensing.Payout.Failure(error)
                }
            },
            onboard: { input throws(Licensing.Payout.Failure) in
                guard let back = Licensing.Checkout.address(input.back), let again = Licensing.Checkout.address(input.again) else {
                    throw .malformed
                }
                let link: Stripe.Account.Link
                do throws(Stripe.Failure) {
                    link = try await stripe.connect.links.create(.init(account: .init(input.account), refresh: again, back: back))
                } catch {
                    throw Licensing.Payout.Failure(error)
                }
                guard link.url.scheme?.value == "https" else { throw .malformed }
                return link.url.description
            },
            ready: { input throws(Licensing.Payout.Failure) in
                do throws(Stripe.Failure) {
                    return try await stripe.connect.accounts.retrieve(id: .init(input.account)).payable == true
                } catch {
                    throw Licensing.Payout.Failure(error)
                }
            },
            pay: { input throws(Licensing.Payout.Failure) in
                try await Self.pay(input.payout, to: input.account, over: stripe)
            }
        )
    }

    public static func stripe(key: Swift.String, over client: HTTP.Client, version: Stripe.Version = "2025-03-31.basil") -> Self {
        guard let stripe = Licensing.Checkout.api(key: key, version: version.description, over: client) else {
            return Self(
                open: { _ throws(Licensing.Payout.Failure) in throw .unavailable(0) },
                onboard: { _ throws(Licensing.Payout.Failure) in throw .unavailable(0) },
                ready: { _ throws(Licensing.Payout.Failure) in throw .unavailable(0) },
                pay: { _ throws(Licensing.Payout.Failure) in throw .unavailable(0) }
            )
        }
        return Self.stripe(stripe)
    }

    static func pay(_ payout: Licensing.Payout, to account: Swift.String, over stripe: Stripe.API) async throws(Licensing.Payout.Failure) -> Swift.String {
        guard payout.amount > 0, let currency = Stripe.Currency(rawValue: payout.currency.uppercased()) else { throw .malformed }
        let transfer = Stripe.Transfer.Create(
            amount: Swift.Int64(payout.amount),
            currency: currency,
            destination: .init(account),
            group: "payout-\(payout.period.from)-\(payout.period.until)",
            metadata: [
                Self.creator: payout.creator,
                "from": "\(payout.period.from)",
                "until": "\(payout.period.until)",
                "receipts": "\(Swift.Set(payout.shares.map(\.receipt)).count)",
            ]
        )
        do throws(Stripe.Failure) {
            return try await stripe.connect.transfers.create(transfer, key: .init(payout.key)).id.description
        } catch {
            throw Licensing.Payout.Failure(error)
        }
    }

    static let creator = "creator"
}
