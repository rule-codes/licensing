import ISO_4217
import ISO_9075_3
import Licensing
import Licensing_SQL
import Licensing_Schema
import SQL
import SQLite
import SQLite_SQL
import Standard_Library_Extensions_Test_Support
import Testing
import Time

extension Licensing.Schema {
    @Suite(.hang) struct Instants {
        static func instant(_ seconds: Int64) -> Time.Instant {
            Time.Instant(secondsSinceUnixEpoch: seconds)
        }

        static func stored(_ column: String, of table: String, in database: SQLite.Database) async throws -> [ISO.`9075`.`2`.Value] {
            let text = ISO.`9075`.`2`.Fragment(stringLiteral: "SELECT \"\(column)\" FROM \"\(table)\"")
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchAll(text) { row throws(ISO.`9075`.`3`.Error) in try row.value(at: 0) }
            }
        }

        @Test func `a grant's moments are stored as whole seconds and read back the same`() async throws {
            let database = try SQLite.Database()
            try await Licensing.Schema.migrate(database)
            let record = Licensing.Grant.Record(
                payment: "p",
                number: "n",
                licensee: "l",
                email: .init("e"),
                plan: "plan",
                term: "once",
                amount: 0,
                currency: .eur,
                since: Self.instant(1_700_000_001),
                subscription: nil,
                test: true,
                scope: nil,
                until: Self.instant(1_700_000_002),
                dependencies: "",
                mailed: Self.instant(1_700_000_003),
                ended: Self.instant(1_700_000_004),
                holder: nil,
                customer: nil,
                reminded: Self.instant(1_700_000_005),
                registrant: "registrant"
            )
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Licensing.Grant.Record.insertion(record).execute(connection)
            }
            let read = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Licensing.Grant.Record.of("p").fetch.one(connection)
            }
            #expect(read == record)
            for (column, seconds) in [("since", 1_700_000_001), ("until", 1_700_000_002), ("mailed", 1_700_000_003), ("ended", 1_700_000_004), ("reminded", 1_700_000_005)] as [(String, Int64)] {
                #expect(try await Self.stored(column, of: "grants", in: database) == [.int(seconds)], "\(column)")
            }
        }

        @Test func `a receipt's moment is stored as whole seconds and read back the same`() async throws {
            let database = try SQLite.Database()
            try await Licensing.Schema.migrate(database)
            let record = Licensing.Receipt.Record(
                id: "r",
                payment: "p",
                subscription: nil,
                amount: 1,
                tax: 0,
                fee: 0,
                currency: .eur,
                moment: Self.instant(1_700_000_006),
                test: true,
                intent: nil,
                dependencies: "html",
                divided: Self.instant(1_700_000_007)
            )
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Licensing.Receipt.Record.insertion(record).execute(connection)
            }
            let read = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Licensing.Receipt.Record.of("r").fetch.one(connection)
            }
            #expect(read == record)
            #expect(try await Self.stored("currency", of: "receipts", in: database) == [.text("eur")])
            #expect(try await Self.stored("moment", of: "receipts", in: database) == [.int(1_700_000_006)])
            #expect(try await Self.stored("divided", of: "receipts", in: database) == [.int(1_700_000_007)])
        }
    }
}
