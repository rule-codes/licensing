import ISO_9075_11
import Licensing
import Licensing_SQL
import Licensing_Schema
import SQL
import SQL_Migrations
import SQL_Test_Support
import SQLite
import SQLite_SQL
import Standard_Library_Extensions_Test_Support
import Testing

@Suite struct `Licensing.Schema Tests` {
    static let deployed = [
        "Grants 7c720d59e3e7e48de09e142bce9d8bcec50de9ab04ba8c4d28fdcce5856a492e",
        "Receipts 4ef8b50960b076b5288660e869f496b0f13b7b0f046828a138ab7c2e3059e990",
        "Grant holders 09b96a5d459ee359ae26628571e24d9b0169d57bf43b881b5ca58cb14e7ec2d8",
        "Grant reminders f294e1ae7eeb0eb36b822890798bbd8ebe5f097aa3cf089afa138cfbce330b91",
        "Subscriptions 9acb47a0164b10652d61f391084d4336684781a2733dd85f06b1bbe62bf23443",
        "Receipt fees 92863db812c65ff7e190ef8b23445e74fb091a343f18214897684acb961cd587",
        "Payouts and refunds cf0a2ad5e23248bf00d9753cea82d6e14b1d87018bf57567eac260b125c95597",
        "Receipt intents 05d1c63a87b4b20511ba0c2319c15ca0628afe0b6fb845ec29d4389ead9e0883",
        "Receipt dependencies ba66a83a880d37a3aa268fba683f5305161d8de62625285296ce59ad49253a7d",
        "Payment rhythms 444a4ef089bb3fdc22481946eeeed2eaf16f1a6ecb2efcc45fea98abdc624eaa",
        "Grant registrants d8db50150c5e7ae8713f6d25afa734869ba92ae28000f2dd0d1bb02e9f5f90e4",
        "Running subscriptions a53c0c71b4f4a7761eb0b0f0037732e22a84e713aecfa1e43b0c6f9581f7ec14",
    ]

    @Test(.hang) func `every deployed migration runs in its order, and none has changed since it was deployed`() async throws {
        let migrator: SQL.Migrator<SQL.Recording> = Licensing.Schema.migrator()
        let violations = try await Laws.violations(of: migrator, locked: Self.deployed.joined(separator: "\n") + "\n")
        let lock = try await Laws.lock(of: migrator)
        #expect(violations.isEmpty, "a schema change is a new migration; the migrations now read:\n\(lock)")
    }

    @Test(.hang) func `a fresh SQLite database holds the tables the records read and write`() async throws {
        let database = try SQLite.Database()
        try await Licensing.Schema.migrate(database)
        let migrated = try await database.schema().tables.filter { $0.name != "_sql_migrations" }
        let declared = [
            Self.table(of: Licensing.Grant.Record.self),
            Self.table(of: Licensing.Receipt.Record.self),
            Self.table(of: Licensing.Payout.Record.self),
            Self.table(of: Licensing.Payout.Schedule.Record.self),
            Self.table(of: Licensing.Refund.Record.self),
            Self.table(of: Licensing.Subscription.Record.self),
            Self.table(of: Licensing.Usage.Record.self),
        ]
        #expect(Self.sorted(migrated) == Self.sorted(declared))
    }
}

extension `Licensing.Schema Tests` {
    struct Table: Equatable, CustomStringConvertible {
        let name: String
        let columns: [Column]

        var description: String {
            (["TABLE \(name)"] + columns.map { "  \($0.name)\($0.nullable ? "" : " NOT NULL")" }).joined(separator: "\n")
        }
    }

    struct Column: Equatable {
        let name: String
        let nullable: Bool
    }

    static func table<Record: SQL.Table>(of record: Record.Type) -> Table {
        Table(
            name: Record.primary.name,
            columns: Record.Definition.all.map { column in
                Column(name: column.name, nullable: column.keyPath.map { type(of: $0).valueType is any Wrapping.Type } ?? true)
            }
        )
    }

    static func sorted(_ tables: [ISO.`9075`.`11`.Schema.Table]) -> [Table] {
        sorted(tables.map { Table(name: $0.name, columns: $0.columns.map { Column(name: $0.name, nullable: $0.nullable) }) })
    }

    static func sorted(_ tables: [Table]) -> [Table] {
        tables.map { Table(name: $0.name, columns: $0.columns.sorted { $0.name < $1.name }) }.sorted { $0.name < $1.name }
    }
}

private protocol Wrapping {}

extension Optional: Wrapping {}
