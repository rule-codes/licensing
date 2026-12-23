public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions.Started: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Licensing.Subscription {
        let subscription = asked.subscription
        if let held = try Licensing.Subscription.Record.of(subscription.id).fetch.one(connection) { return Licensing.Subscription(held) }
        try Licensing.Subscription.Record.insertion(Licensing.Subscription.Record(subscription)).execute(connection)
        return subscription
    }
}
