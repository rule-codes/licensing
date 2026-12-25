public import ISO_9075_3
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Refunds: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.`3`.Error) -> [Licensing.Refund.Counted] {
        let taken = Licensing.Refund.Record.within(from: asked.from, until: asked.until)
        let receipts = try Licensing.Receipt.Record.where { $0.id.in(taken.select { $0.receipt }) }.fetch.all(connection)
        let held = receipts.reduce(into: [Swift.String: Licensing.Receipt.Record]()) { $0[$1.id] = $1 }
        return try taken.fetch.all(connection)
            .map(Licensing.Refund.init)
            .sorted { ($0.moment, $0.id) < ($1.moment, $1.id) }
            .map { refund in
                let receipt = held[refund.receipt]
                return Licensing.Refund.Counted(refund: refund, receipt: receipt.map(Licensing.Receipt.init), dependencies: receipt?.list ?? [], divided: receipt?.divided)
            }
    }
}
