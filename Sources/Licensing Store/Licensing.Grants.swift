public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
import SQL
import Time

extension Licensing.Grants {
    public init<Database: ISO.`9075`.Database>(_ database: Database) {
        self.init(
            record: { input throws(Licensing.Unavailable) in
                let grant = input.grant
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Grant in
                    if let held = try Licensing.Grant.Record.of(grant.payment).fetch.one(connection) { return Licensing.Grant(held) }
                    try Licensing.Grant.Record.insertion(Licensing.Grant.Record(grant)).execute(connection)
                    return grant
                }
            },
            grant: { input throws(Licensing.Unavailable) in
                let payment = input.payment
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Grant? in
                    try Licensing.Grant.Record.of(payment).fetch.one(connection).map(Licensing.Grant.init)
                }
            },
            held: { input throws(Licensing.Unavailable) in
                let holder = input.holder
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Grant] in
                    try Licensing.Grant.Record.held(by: holder).fetch.all(connection)
                        .map(Licensing.Grant.init)
                        .sorted { ($0.since, $0.payment) > ($1.since, $1.payment) }
                }
            },
            entitled: { input throws(Licensing.Unavailable) in
                let holder = input.holder
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Grant] in
                    try Licensing.Grant.Record.held(by: holder).fetch.all(connection)
                        .map(Licensing.Grant.init)
                        .filter { !$0.test }
                        .sorted { ($0.since, $0.payment) > ($1.since, $1.payment) }
                }
            },
            mailed: { input throws(Licensing.Unavailable) in
                let (payment, moment) = (input.payment, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Grant.Record.mailing(payment, at: moment).execute(connection)
                }
            },
            depends: { input throws(Licensing.Unavailable) in
                let (payment, dependencies, moment) = (input.payment, input.dependencies, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Grant.Record.depending(payment, on: dependencies).execute(connection)
                    guard !dependencies.isEmpty, let held = try Licensing.Grant.Record.of(payment).fetch.one(connection) else { return }
                    try Licensing.Receipt.Record.dividing(payment: payment, over: dependencies, at: moment).execute(connection)
                    if let subscription = held.subscription {
                        try Licensing.Receipt.Record.dividing(subscription: subscription, over: dependencies, at: moment).execute(connection)
                    }
                }
            },
            received: { input throws(Licensing.Unavailable) in
                let receipt = input.receipt
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.Bool in
                    if try Licensing.Receipt.Record.of(receipt.id).fetch.one(connection) != nil { return false }
                    var grants: [Licensing.Grant.Record] = []
                    if let payment = receipt.payment {
                        grants = try Licensing.Grant.Record.of(payment).fetch.all(connection)
                    } else if let subscription = receipt.subscription {
                        grants = try Licensing.Grant.Record.renewed(by: subscription).fetch.all(connection)
                    }
                    let dependencies = grants.lazy.map(Licensing.Grant.init).first { !$0.dependencies.isEmpty }?.dependencies ?? []
                    try Licensing.Receipt.Record.insertion(Licensing.Receipt.Record(receipt, dependencies: dependencies)).execute(connection)
                    return true
                }
            },
            receipts: { input throws(Licensing.Unavailable) in
                let (from, until) = (input.from, input.until)
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Receipt.Counted] in
                    try Licensing.Receipt.Record.counting(from: from, until: until).fetch.all(connection)
                        .sorted { ($0.moment, $0.id) < ($1.moment, $1.id) }
                        .map { Licensing.Receipt.Counted(receipt: Licensing.Receipt($0), dependencies: $0.list, divided: $0.divided) }
                }
            },
            extended: { input throws(Licensing.Unavailable) in
                let (payment, until) = (input.payment, input.until)
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Grant? in
                    guard let held = try Licensing.Grant.Record.of(payment).fetch.one(connection), held.amount == 0 else { return nil }
                    try Licensing.Grant.Record.extending(payment, until: until).execute(connection)
                    var grant = Licensing.Grant(held)
                    grant.until = until
                    grant.reminded = nil
                    return grant
                }
            },
            lapsing: { input throws(Licensing.Unavailable) in
                let before = input.before
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Grant] in
                    try Licensing.Grant.Record.all.fetch.all(connection)
                        .map(Licensing.Grant.init)
                        .filter { grant in !grant.test && grant.reminded == nil && grant.until.map { $0 < before } ?? false }
                        .sorted { ($0.until ?? Time.Instant(secondsSinceUnixEpoch: 0), $0.payment) < ($1.until ?? Time.Instant(secondsSinceUnixEpoch: 0), $1.payment) }
                }
            },
            reminded: { input throws(Licensing.Unavailable) in
                let (payment, moment) = (input.payment, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Grant.Record.reminding(payment, at: moment).execute(connection)
                }
            },
            refunded: { input throws(Licensing.Unavailable) in
                let refund = input.refund
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.Bool in
                    if try Licensing.Refund.Record.of(refund.id).fetch.one(connection) != nil { return false }
                    try Licensing.Refund.Record.insertion(Licensing.Refund.Record(refund)).execute(connection)
                    return true
                }
            },
            returned: { input throws(Licensing.Unavailable) in
                let (intent, total, moment, test) = (input.intent, input.total, input.moment, input.test)
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.Bool in
                    guard let held = try Licensing.Receipt.Record.paid(by: intent).fetch.one(connection), held.test == test else { return false }
                    let receipt = Licensing.Receipt(held)
                    let earlier = try Licensing.Refund.Record.returning(receipt.id).fetch.all(connection).map(Licensing.Refund.init)
                    guard let refund = receipt.refund(returning: total, after: earlier, at: moment) else { return false }
                    try Licensing.Refund.Record.insertion(Licensing.Refund.Record(refund)).execute(connection)
                    return true
                }
            },
            refunds: { input throws(Licensing.Unavailable) in
                let (from, until) = (input.from, input.until)
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Refund.Counted] in
                    let taken = Licensing.Refund.Record.within(from: from, until: until)
                    let receipts = try Licensing.Receipt.Record.where { $0.id.in(taken.select { $0.receipt }) }.fetch.all(connection)
                    let held = receipts.reduce(into: [Swift.String: Licensing.Receipt.Record]()) { $0[$1.id] = $1 }
                    return try taken.fetch.all(connection)
                        .map(Licensing.Refund.init)
                        .sorted { ($0.moment, $0.id) < ($1.moment, $1.id) }
                        .map { refund in
                            Licensing.Refund.Counted(refund: refund, dependencies: held[refund.receipt]?.list ?? [], divided: held[refund.receipt]?.divided)
                        }
                }
            },
            settled: { input throws(Licensing.Unavailable) in
                let payout = input.payout
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.String? in
                    try Licensing.Payout.Record.of(payout).fetch.one(connection)?.reference
                }
            },
            settle: { input throws(Licensing.Unavailable) in
                let (payout, reference, moment) = (input.payout, input.reference, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    if try Licensing.Payout.Record.of(payout).fetch.one(connection) != nil { return }
                    try Licensing.Payout.Record.insertion(Licensing.Payout.Record(payout, reference: reference, paid: moment)).execute(connection)
                }
            },
            ended: { input throws(Licensing.Unavailable) in
                let (subscription, moment) = (input.subscription, input.moment)
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.Int in
                    let running = try Licensing.Grant.Record.renewed(by: subscription).fetch.all(connection).filter { $0.ended == nil }
                    for row in running {
                        try Licensing.Grant.Record.ending(row.payment, at: moment).execute(connection)
                    }
                    return running.count
                }
            }
        )
    }
}
