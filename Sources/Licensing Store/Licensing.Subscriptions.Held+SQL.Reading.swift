public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions.Held: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> [Licensing.Subscription] {
        try Licensing.Subscription.Record.held(by: asked.holder).fetch.all(connection).map(Licensing.Subscription.init)
    }
}
