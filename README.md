# licensing

Software licences: keys, grants, sales and creators' payouts

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/licensing", branch: "main")`
- `.product(name: "Licensing", package: "licensing")`
- `.product(name: "Licensing Keychain", package: "licensing")`
- `.product(name: "Licensing Keychain Foundation Integration", package: "licensing")`
- `.product(name: "Licensing SQL", package: "licensing")`
- `.product(name: "Licensing Schema", package: "licensing")`
- `.product(name: "Licensing Store", package: "licensing")`
- `.product(name: "Licensing Sale", package: "licensing")`
- `.product(name: "Licensing Acknowledgements", package: "licensing")`
- `.product(name: "Licensing API", package: "licensing")`
- `.product(name: "Licensing Shop", package: "licensing")`

## Products

- `Licensing` (library)
- `Licensing Keychain` (library)
- `Licensing Keychain Foundation Integration` (library)
- `Licensing SQL` (library)
- `Licensing Schema` (library)
- `Licensing Store` (library)
- `Licensing Sale` (library)
- `Licensing Acknowledgements` (library)
- `Licensing API` (library)
- `Licensing Shop` (library)

A remote `Licensing.Client` needs no target of its own. With the trait `API`, `Licensing API` gives each call its route, and `Licensing.Client(over:)` builds the client over any transport of http-router. `HTTP Client` of http-client is one, with the trait `Interface`: `Licensing.Client(over: client.origin(address))`. The server answers with `HTTP.answer(request, with: implementation)`.

## Traits

- `API`
- `Shop`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Licensing

- `Licensing` (enum)
- `Licensing.Build` (struct)
- `Licensing.Checkout` (struct)
- `Licensing.Checkout.Delivery` (struct)
- `Licensing.Checkout.Event` (enum)
- `Licensing.Checkout.Event.Paid` (struct)
- `Licensing.Checkout.Failure` (enum)
- `Licensing.Checkout.Interface` (protocol)
- `Licensing.Client` (struct)
- `Licensing.Client.Failure` (enum)
- `Licensing.Client.Interface` (protocol)
- `Licensing.Configuration` (struct)
- `Licensing.Configuration.Build` (enum)
- `Licensing.Configuration.Refusal` (enum)
- `Licensing.Diagnostics` (enum)
- `Licensing.Diagnostics.Report` (struct)
- `Licensing.Email` (struct)
- `Licensing.Failure` (enum)
- `Licensing.Grant` (struct)
- `Licensing.Grant.Term` (enum)
- `Licensing.Grants` (struct)
- `Licensing.Grants.Interface` (protocol)
- `Licensing.Key` (struct)
- `Licensing.Keys` (struct)
- `Licensing.Keys.Interface` (protocol)
- `Licensing.Keys.Unavailable` (enum)
- `Licensing.License` (struct)
- `Licensing.Meter` (struct)
- `Licensing.Meter.Event` (enum)
- `Licensing.Meter.Interface` (protocol)
- `Licensing.Meter.Reading` (struct)
- `Licensing.Mode` (enum)
- `Licensing.Payout` (struct)
- `Licensing.Payout.Failure` (enum)
- `Licensing.Payout.Invoice` (enum)
- `Licensing.Payout.Invoice.Failure` (enum)
- `Licensing.Payout.Paid` (struct)
- `Licensing.Payout.Period` (struct)
- `Licensing.Payout.Redirection` (struct)
- `Licensing.Payout.Rhythm` (enum)
- `Licensing.Payout.Schedule` (struct)
- `Licensing.Payout.Schedule.Change` (struct)
- `Licensing.Payouts` (struct)
- `Licensing.Payouts.Interface` (protocol)
- `Licensing.Pool` (struct)
- `Licensing.Pool.Package` (struct)
- `Licensing.Pool.Part` (struct)
- `Licensing.Purchase` (struct)
- `Licensing.Receipt` (struct)
- `Licensing.Receipt.Counted` (struct)
- `Licensing.Receipt.Share` (struct)
- `Licensing.Refund` (struct)
- `Licensing.Refund.Counted` (struct)
- `Licensing.Resend` (struct)
- `Licensing.Revocations` (struct)
- `Licensing.Scheme` (struct)
- `Licensing.Status` (enum)
- `Licensing.Subscription` (struct)
- `Licensing.Subscription.Offer` (struct)
- `Licensing.Subscriptions` (struct)
- `Licensing.Subscriptions.Interface` (protocol)
- `Licensing.Trial` (struct)
- `Licensing.Unavailable` (struct)
- `Licensing.Updates` (enum)
- `Licensing.Usage` (struct)
- `Licensing.Usage.Day` (struct)
- `Licensing.Usage.Report` (struct)

### Licensing_API

- `Licensing.Client.Failure.Refusal` (struct)
- `Licensing.Client.Failure.Refusal.Body` (typealias)
- `Licensing.Client.Failure.Refusal.Buffer` (typealias)
- `Licensing.Client.Failure.Refusal.Failure` (typealias)
- `Licensing.Client.Failure.Refusal.Input` (typealias)
- `Licensing.Client.Failure.Refusal.Output` (typealias)

### Licensing_Acknowledgements

- `Licensing.Acknowledgements` (struct)
- `Licensing.Acknowledgements.Entry` (struct)
- `Licensing.Acknowledgements.License` (enum)
- `Licensing.Acknowledgements.Shipped` (struct)

### Licensing_SQL

- `Licensing.Grant.Record` (struct)
- `Licensing.Payout.Record` (struct)
- `Licensing.Payout.Schedule.Record` (struct)
- `Licensing.Receipt.Record` (struct)
- `Licensing.Refund.Record` (struct)
- `Licensing.Seconds` (typealias)
- `Licensing.Subscription.Record` (struct)
- `Licensing.Usage.Record` (struct)

### Licensing_Sale

- `Licensing.Metering` (struct)
- `Licensing.Metering.Failure` (enum)
- `Licensing.Metering.Outcome` (enum)
- `Licensing.Sale` (struct)
- `Licensing.Sale.Failure` (enum)
- `Licensing.Sale.Outcome` (enum)

### Licensing_Schema

- `Licensing.Schema` (enum)

## Operations

### `Licensing.Checkout`

- `open(purchase:)`
- `manage(customer:back:)`
- `read(delivery:)`

### `Licensing.Client`

- `send(product:report:)`: `POST /diagnostics/{product}`
- `resend(product:request:)`: `POST /licenses/{product}/resend`

### `Licensing.Grants`

- `record(grant:)`
- `grant(payment:)`
- `held(holder:)`
- `entitled(holder:)`
- `mailed(payment:moment:)`
- `depends(payment:dependencies:moment:)`
- `received(receipt:)`
- `receipts(from:until:)`
- `extended(payment:until:)`
- `lapsing(before:)`
- `reminded(payment:moment:)`
- `refunded(refund:)`
- `refunds(from:until:)`
- `settled(payout:)`
- `settle(payout:reference:moment:)`
- `schedule(creator:)`
- `choose(creator:rhythm:moment:)`
- `ended(subscription:moment:)`

### `Licensing.Keys`

- `callAsFunction()`
- `store(_:)`
- `trial(_:)`
- `activated()`

### `Licensing.Meter`

- `open(offer:)`
- `report(reading:)`
- `manage(customer:back:)`
- `read(delivery:)`

### `Licensing.Payouts`

- `open(payee:email:)`
- `onboard(account:back:again:)`
- `ready(account:)`
- `pay(payout:account:)`

### `Licensing.Subscriptions`

- `started(subscription:)`
- `ended(subscription:)`
- `opened(id:moment:)`
- `closed(id:moment:)`
- `held(holder:)`
- `kept(report:)`
- `sent(holder:day:moment:)`
