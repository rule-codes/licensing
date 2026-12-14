public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
import SQL

extension Licensing.Subscriptions {
    public init<Database: ISO.`9075`.Database>(_ database: Database) {
        self.init(
            started: { input throws(Licensing.Unavailable) in
                let subscription = input.subscription
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Subscription in
                    if let held = try Licensing.Subscription.Record.of(subscription.id).fetch.one(connection) { return Licensing.Subscription(held) }
                    try Licensing.Subscription.Record.insertion(Licensing.Subscription.Record(subscription)).execute(connection)
                    return subscription
                }
            },
            ended: { input throws(Licensing.Unavailable) in
                let subscription = input.subscription
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Subscription in
                    guard let held = try Licensing.Subscription.Record.of(subscription.id).fetch.one(connection) else {
                        try Licensing.Subscription.Record.insertion(Licensing.Subscription.Record(subscription)).execute(connection)
                        return subscription
                    }
                    var kept = Licensing.Subscription(held)
                    guard kept.until == nil, let until = subscription.until else { return kept }
                    try Licensing.Subscription.Record.ending(subscription.id, at: until).execute(connection)
                    kept.until = until
                    return kept
                }
            },
            opened: { input throws(Licensing.Unavailable) in
                let (id, moment) = (input.id, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Subscription.Record.opening(id, at: moment).execute(connection)
                }
            },
            closed: { input throws(Licensing.Unavailable) in
                let (id, moment) = (input.id, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Subscription.Record.closing(id, at: moment).execute(connection)
                }
            },
            held: { input throws(Licensing.Unavailable) in
                let holder = input.holder
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> [Licensing.Subscription] in
                    try Licensing.Subscription.Record.held(by: holder).fetch.all(connection).map(Licensing.Subscription.init)
                }
            },
            kept: { input throws(Licensing.Unavailable) in
                let report = input.report
                return try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) -> Licensing.Usage.Report in
                    if let held = try Licensing.Usage.Record.of(report.usage.holder, over: report.usage.day).fetch.one(connection) {
                        return Licensing.Usage.Report(held)
                    }
                    try Licensing.Usage.Record.insertion(Licensing.Usage.Record(report)).execute(connection)
                    return report
                }
            },
            sent: { input throws(Licensing.Unavailable) in
                let (holder, day, moment) = (input.holder, input.day, input.moment)
                try await database.write(as: Licensing.Unavailable.self) { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
                    try Licensing.Usage.Record.sending(holder, over: day, at: moment).execute(connection)
                }
            }
        )
    }
}
