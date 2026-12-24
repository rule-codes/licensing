public import ISO_9075_3
public import Licensing
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions: SQL.Interface {
    public init<Database: ISO.`9075`.`3`.Database>(_ database: Database) {
        self.init(over: database)
    }
}
