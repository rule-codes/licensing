public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Returned: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Swift.Bool {
        guard let held = try Licensing.Receipt.Record.paid(by: asked.intent).fetch.one(connection), held.test == asked.test else { return false }
        let receipt = Licensing.Receipt(held)
        let earlier = try Licensing.Refund.Record.returning(receipt.id).fetch.all(connection).map(Licensing.Refund.init)
        guard let refund = receipt.refund(returning: asked.total, after: earlier, at: asked.moment) else { return false }
        try Licensing.Refund.Record.insertion(Licensing.Refund.Record(refund)).execute(connection)
        return true
    }
}
