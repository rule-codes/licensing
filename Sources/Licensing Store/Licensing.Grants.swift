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
                    try Licensing.Grant.Record.mailing(payment, at: Time.Instant(secondsSinceUnixEpoch: Swift.Int64(moment))).execute(connection)
                }
            },
            depends: { input throws(Licensing.Unavailable) in
                let (payment, dependencies) = (input.payment, input.dependencies)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Grant.Record.depending(payment, on: dependencies).execute(connection)
                }
            },
            received: { input throws(Licensing.Unavailable) in
                let receipt = input.receipt
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.Bool in
                    if try Licensing.Receipt.Record.of(receipt.id).fetch.one(connection) != nil { return false }
                    try Licensing.Receipt.Record.insertion(Licensing.Receipt.Record(receipt)).execute(connection)
                    return true
                }
            },
            receipts: { input throws(Licensing.Unavailable) in
                let (from, until) = (input.from, input.until)
                return try await database.read(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Receipt.Counted] in
                    let grants = try Licensing.Grant.Record.all.fetch.all(connection).map(Licensing.Grant.init)
                    return try Licensing.Receipt.Record.all.fetch.all(connection)
                        .map(Licensing.Receipt.init)
                        .filter { $0.moment >= from && $0.moment < until }
                        .sorted { ($0.moment, $0.id) < ($1.moment, $1.id) }
                        .map { receipt in
                            let grant = grants.first { grant in
                                receipt.payment.map { $0 == grant.payment } ?? false || receipt.subscription.map { $0 == grant.subscription } ?? false
                            }
                            return Licensing.Receipt.Counted(receipt: receipt, dependencies: grant?.dependencies ?? [])
                        }
                }
            },
            extended: { input throws(Licensing.Unavailable) in
                let (payment, until) = (input.payment, input.until)
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Grant? in
                    guard let held = try Licensing.Grant.Record.of(payment).fetch.one(connection), held.amount == 0 else { return nil }
                    try Licensing.Grant.Record.extending(payment, until: Time.Instant(secondsSinceUnixEpoch: Swift.Int64(until))).execute(connection)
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
                        .sorted { ($0.until ?? 0, $0.payment) < ($1.until ?? 0, $1.payment) }
                }
            },
            reminded: { input throws(Licensing.Unavailable) in
                let (payment, moment) = (input.payment, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Grant.Record.reminding(payment, at: Time.Instant(secondsSinceUnixEpoch: Swift.Int64(moment))).execute(connection)
                }
            },
            ended: { input throws(Licensing.Unavailable) in
                let (subscription, moment) = (input.subscription, input.moment)
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Swift.Int in
                    let running = try Licensing.Grant.Record.renewed(by: subscription).fetch.all(connection).filter { $0.ended == nil }
                    for row in running {
                        try Licensing.Grant.Record.ending(row.payment, at: Time.Instant(secondsSinceUnixEpoch: Swift.Int64(moment))).execute(connection)
                    }
                    return running.count
                }
            }
        )
    }
}
