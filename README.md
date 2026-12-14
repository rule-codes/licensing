# licensing

The general part of selling a licence: an offline licence key and checking it, a grant of a commercial licence, a
subscription per used unit, and the interfaces a payment provider answers. It names no vendor of its own; the answer over
Stripe is `Licensing Checkout` until it moves to the target `Stripe Licensing` of `stripe` (rule-codes/Issues#189).

A purchase yields an **offline licence**: a JSON payload (product, email, edition, purchase, issue date, updates-until
date) signed with Ed25519. An app checks it against a public key built into it; nothing is asked of a server at launch. A
licence works forever for builds whose features were released before its updates end, and for every security fix to
those features, whenever it is released.

A build's version (`CFBundleVersion`) says which: `yyyyMMdd` is a feature release on that day, and `yyyyMMdd.yyyyMMdd` a
security fix to the features of the first day, released on the second (`Licensing.Build`). Sparkle sorts these versions by
features and then by fix, so a fix to older features never replaces a later feature release.

| Target | What it holds |
|---|---|
| `Licensing` | The core: the payload (`Licensing.License`), the key a buyer pastes (`Licensing.Key`), signing and checking, build versions; `Configuration` and `Status` (trial, licensed, expired); revocations, updates and payouts; the interfaces `Licensing.Checkout`, `Licensing.Meter`, `Licensing.Grants`, `Licensing.Subscriptions` and `Licensing.Payouts`. |
| `Licensing Keychain` | An app's key and trial start in the login keychain. |
| `Licensing SQL`, `Licensing Schema`, `Licensing Store` | A grant (`Licensing.Grant`: a commercial licence someone paid for) as a row, the migrator of the `grants` table, and `Licensing.Grants` over any ISO 9075 database. The same for a subscription per used unit: the tables `subscriptions` and `usage`, and `Licensing.Subscriptions`. `Migrations.lock` holds each migration's hash. |
| `Licensing Checkout` | `Licensing.Checkout`, `Licensing.Meter` and `Licensing.Payouts` over Stripe. |
| `Licensing Sale` | `Licensing.Sale`: a delivery becomes a recorded grant and one letter, once; an ended subscription ends its grants. A host composes it; the offer (what is sold and for how much) is the host's. `Licensing.Metering`: a subscription per used unit, see below. |

Ed25519 comes from apple/swift-crypto until the nucleus has it.

A product uses licensing through its core, `Licensing`; an app keeps its own `@Interface` over the keychain and its own
licence window.

## A subscription per used unit

`Licensing.Metering` (in `Licensing Sale`) sells a service per used unit. An account gives a card once on Stripe's Checkout
page and gets a subscription on a metered price; the seller reports each closed UTC day's units; Stripe invoices them.
Licensing knows no unit, no free amount and no price: the host gives the price's id and the name of its meter's events as
settings, and reports the units an account must pay for.

A host makes one with `Licensing.Metering(subscriptions:meter:price:event:started:ended:)`: the store
`Licensing.Subscriptions(database)`, the adapter `Licensing.Meter.stripe(_:secret:)` over a `Stripe.API` (or
`.stripe(key:secret:over:)` over a client), and two functions of its own that act on a start and on an end. An account is
an opaque id the host gives, the `holder`. Each call fails with a `Licensing.Metering.Failure`.

| Call | What it does |
|---|---|
| `open(holder:paid:left:)` | The address of Stripe's page where the account subscribes to the price. `subscribed` when the account has a running subscription. |
| `receive(_:)` | Takes one of Stripe's signed deliveries. `checkout.session.completed` of such a session keeps the subscription and calls `started`; `customer.subscription.deleted` keeps its end and calls `ended`. Each is kept first and noted after the host's function returned, so a delivery sent twice acts once (`known`), and a function that threw runs when Stripe sends it again. A start that arrives after its end starts nothing. A delivery of another sale is `ignored`, so a host gives every delivery to this and to `Licensing.Sale`. |
| `running(holder:)` | The account's running subscription, or nil. |
| `report(_:at:)` | Reports a `Licensing.Usage` (account, `Licensing.Usage.Day`, units) and answers whether this call sent it. One row is kept for each account and day, with the units first reported; once Stripe took it, a later report of that account and day answers false, whatever its units. `unsubscribed` without a running subscription. |
| `manage(holder:back:)` | The address of Stripe's billing portal for the customer of the account's newest subscription. |

Usage goes to Stripe as a billing meter event, not as a usage record: the meter event is in Stripe's API at both versions
licensing sends, and the usage record left at
basil (the README of rule-codes/stripe has the sources). The event's `identifier`, and the request's idempotency key, is
the subscription's id and the day's number, so a report that is repeated because the note after it failed counts once at
Stripe. Stripe holds an identifier for at least 24 hours only; the row is what holds it for good. The event's time is the
moment of the report, not a moment in the reported day: Stripe puts no usage on an invoice that is final, so a day
reported late is billed in the period that runs. Units of zero send nothing. Units used on a subscription's last day,
after Stripe's last invoice, are not billed.

The session and its subscription carry the metadata `sale: licensing-meter`, `holder` and `price`.

## Revocations

A licence whose purchase was wholly refunded or disputed is revoked. A seller serves the list of those purchases, signed
with its live key (`Licensing.Revocations`). An app fetches it when `Licensing.Revocations.due` says so (a week after its
last check), keeps the newest list it verified, and passes it to `Licensing.Status`, which then reads a revoked key as
`.expired(.revoked)`. An app that cannot fetch keeps the list it has, so an offline Mac keeps working.

## Updates

A license brings newer builds for a year (`Licensing.Updates`); after that the app keeps working and installs no newer
feature release. `Licensing.Status.updates(at:)` says which, so the app can say so calmly, and link to
`Licensing.Configuration.upgrade`.
