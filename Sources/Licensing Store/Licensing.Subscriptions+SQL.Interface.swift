public import ISO_9075_Call_Level_Interface
public import Licensing
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions: SQL.Interface {
    public init<Database: ISO.`9075`.Database>(_ database: Database) {
        self.init(over: database)
    }
}
