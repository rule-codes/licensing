public import ISO_9075_3
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Receipts: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.`3`.Error) -> [Licensing.Receipt.Counted] {
        try Licensing.Receipt.Record.counting(from: asked.from, until: asked.until).fetch.all(connection)
            .sorted { ($0.moment, $0.id) < ($1.moment, $1.id) }
            .map { Licensing.Receipt.Counted(receipt: Licensing.Receipt($0), dependencies: $0.list, divided: $0.divided) }
    }
}
