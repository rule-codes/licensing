public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions.Ended: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Licensing.Subscription {
        let subscription = asked.subscription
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
}
