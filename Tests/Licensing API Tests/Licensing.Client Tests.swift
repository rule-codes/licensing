#if API
    import Byte
    import HTTP
    import HTTP_Client
    import HTTP_Client_Interface
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Licensing
    import Licensing_API
    import Licensing_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite struct `Licensing.Client Tests` {

        actor Seen {
            var all: [HTTP.Router.Request] = []
            func record(_ request: HTTP.Router.Request) { all.append(request) }
        }

        actor Taken {
            var all: [String] = []
            func record(_ report: String) { all.append(report) }
        }

        static func server(seen: Seen, taken: Taken) -> Licensing.Client {
            let implementation = Licensing.Client(
                send: { input throws(Licensing.Client.Failure) in
                    guard input.report.summary != "refuse" else { throw .refused(422) }
                    await taken.record("\(input.product):\(input.report.summary)")
                },
                resend: { input throws(Licensing.Client.Failure) in
                    guard input.request.email.written.contains("@") else { throw .refused(400) }
                    await taken.record("resend:\(input.product):\(input.request.email)")
                }
            )
            return Licensing.Client(
                sending: { request in
                    await seen.record(request)
                    return await HTTP.answer(request, with: implementation)
                }
            )
        }

        func text(_ bytes: [Byte]?) -> String {
            String(decoding: bytes ?? [], as: UTF8.self)
        }

        @Test(.hang) func `a report goes out on POST /diagnostics/product and its reply comes back`() async throws {
            let seen = Seen()
            let taken = Taken()
            let report = Licensing.Diagnostics(build: "20261221", system: "macOS 27", summary: "crash", log: "line")
            try await Self.server(seen: seen, taken: taken).send(product: "films", report: report)
            #expect(await seen.all.map(\.method) == [.post])
            #expect(await seen.all.map(\.target.reference) == ["/diagnostics/films"])
            #expect(
                await seen.all.map { text($0.content) }
                    == [#"{"build":"20261221","system":"macOS 27","summary":"crash","log":"line"}"#]
            )
            #expect(await taken.all == ["films:crash"])
        }

        @Test(.hang) func `a resent licence goes out on POST /licenses/product/resend`() async throws {
            let seen = Seen()
            let taken = Taken()
            try await Self.server(seen: seen, taken: taken).resend(product: "films", request: .init(email: .init("a@b.com")))
            #expect(await seen.all.map(\.target.reference) == ["/licenses/films/resend"])
            #expect(await seen.all.map { text($0.content) } == [#"{"email":"a@b.com"}"#])
            #expect(await taken.all == ["resend:films:a@b.com"])
        }

        @Test(.hang) func `a refusal of the server is the failure of the call`() async throws {
            let client = Self.server(seen: Seen(), taken: Taken())
            await #expect(throws: Licensing.Client.Failure.refused(422)) {
                try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "refuse"))
            }
            await #expect(throws: Licensing.Client.Failure.refused(400)) {
                try await client.resend(product: "films", request: .init(email: .init("nobody")))
            }
        }

        @Test(.hang) func `a reply that is neither an acknowledgement nor a refusal is unreadable`() async throws {
            let client = Licensing.Client(sending: { _ in .init(status: HTTP.Status(302)) })
            await #expect(throws: Licensing.Client.Failure.unreadable) {
                try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "x"))
            }
        }

        @Test(.hang) func `over an HTTP client each call reaches the origin and the server answers it by route`() async throws {
            let seen = Seen()
            let taken = Taken()
            let implementation = Licensing.Client(
                send: { input throws(Licensing.Client.Failure) in await taken.record("\(input.product):\(input.report.summary)") },
                resend: { input throws(Licensing.Client.Failure) in await taken.record("resend:\(input.product):\(input.request.email)") }
            )
            let transport = HTTP.Client.answered { request in
                await seen.record(request)
                return await HTTP.answer(request, with: implementation)
            }
            let client = Licensing.Client(over: transport.origin(try IETF.RFC.`3986`.URI("https://rule.codes")))
            try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "crash"))
            try await client.resend(product: "films", request: .init(email: .init("a@b.com")))
            #expect(await seen.all.map(\.target.reference) == ["https://rule.codes/diagnostics/films", "https://rule.codes/licenses/films/resend"])
            #expect(await taken.all == ["films:crash", "resend:films:a@b.com"])
        }

        struct Offline: Swift.Error {}

        @Test(.hang) func `an error of the client is the unreachable failure`() async throws {
            let client = Licensing.Client(sending: { _ throws(Offline) in throw Offline() })
            await #expect(throws: Licensing.Client.Failure.unreachable) {
                try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "x"))
            }
        }

        @Test func `only a refusal is written as a reply`() throws {
            var reply = HTTP.Router.Response(status: HTTP.Status(200))
            try Licensing.Client.Failure.refusal.serialize(.refused(422), into: &reply)
            #expect(reply.status == HTTP.Status(422))
            for failure in [Licensing.Client.Failure.unreachable, .unreadable] {
                #expect(throws: HTTP.Router.Error.unprintable) { try Licensing.Client.Failure.refusal.serialize(failure, into: &reply) }
            }
            #expect(reply.status == HTTP.Status(422))
        }
    }

    extension `Licensing.Client Tests` {
        @Test(.hang) func `a report can be sent again`() async throws {
            let client = `Licensing.Client Tests`.server(seen: .init(), taken: .init())
            let report = Licensing.Diagnostics(build: "20261221", system: "macOS 27", summary: "crash", log: "line")
            #expect(try await Licensing.Laws.repeats(report, of: "films", over: client))
        }
    }
#endif
