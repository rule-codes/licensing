public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Depends: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) {
        let (payment, dependencies, moment) = (asked.payment, asked.dependencies, asked.moment)
        try Licensing.Grant.Record.depending(payment, on: dependencies).execute(connection)
        guard !dependencies.isEmpty, let held = try Licensing.Grant.Record.of(payment).fetch.one(connection) else { return }
        try Licensing.Receipt.Record.dividing(payment: payment, over: dependencies, at: moment).execute(connection)
        if let subscription = held.subscription {
            try Licensing.Receipt.Record.dividing(subscription: subscription, over: dependencies, at: moment).execute(connection)
        }
    }
}
