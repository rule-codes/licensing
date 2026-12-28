public import ISO_9075_3
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions.Running: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.`3`.Error) -> Licensing.Subscription.Page {
        let page = try Licensing.Subscription.Record.running(at: asked.price)
            .fetch.page(connection, unique: { $0.id.asc() }, after: asked.after, limit: asked.limit).page
        return Licensing.Subscription.Page(subscriptions: try page.rows.values(), more: page.more)
    }
}
