public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Received: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Swift.Bool {
        let receipt = asked.receipt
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
}
