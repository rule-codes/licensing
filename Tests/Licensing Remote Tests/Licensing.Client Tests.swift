#if Remote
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
    import Licensing_Remote
    import Synchronization
    import Testing

    @Suite struct `Licensing.Client Tests` {

        final class Seen: Sendable {
            let requests = Mutex<[HTTP.Router.Request]>([])
            var all: [HTTP.Router.Request] { requests.withLock { $0 } }
        }

        final class Taken: Sendable {
            let reports = Mutex<[String]>([])
            var all: [String] { reports.withLock { $0 } }
        }

        static func server(seen: Seen, taken: Taken) -> Licensing.Client {
            let implementation = Licensing.Client(
                send: { input throws(Licensing.Client.Failure) in
                    guard input.report.summary != "refuse" else { throw .refused(422) }
                    taken.reports.withLock { $0.append("\(input.product):\(input.report.summary)") }
                },
                resend: { input throws(Licensing.Client.Failure) in
                    guard input.request.email.written.contains("@") else { throw .refused(400) }
                    taken.reports.withLock { $0.append("resend:\(input.product):\(input.request.email)") }
                }
            )
            return Licensing.Client(
                sending: HTTP.Client.answered { request in
                    seen.requests.withLock { $0.append(request) }
                    return await HTTP.answer(request, with: implementation)
                }
            )
        }

        func text(_ bytes: [Byte]?) -> String {
            String(decoding: (bytes ?? []).map(\.bitPattern), as: UTF8.self)
        }

        @Test(.timeLimit(.minutes(1))) func `a report goes out on POST /diagnostics/product and its reply comes back`() async throws {
            let seen = Seen()
            let taken = Taken()
            let report = Licensing.Diagnostics(build: "20261221", system: "macOS 27", summary: "crash", log: "line")
            try await Self.server(seen: seen, taken: taken).send(product: "films", report: report)
            #expect(seen.all.map(\.method) == [.post])
            #expect(seen.all.map(\.target.reference) == ["/diagnostics/films"])
            #expect(
                seen.all.map { text($0.content) }
                    == [#"{"build":"20261221","system":"macOS 27","summary":"crash","log":"line"}"#]
            )
            #expect(taken.all == ["films:crash"])
        }

        @Test(.timeLimit(.minutes(1))) func `a resent licence goes out on POST /licenses/product/resend`() async throws {
            let seen = Seen()
            let taken = Taken()
            try await Self.server(seen: seen, taken: taken).resend(product: "films", request: .init(email: .init("a@b.com")))
            #expect(seen.all.map(\.target.reference) == ["/licenses/films/resend"])
            #expect(seen.all.map { text($0.content) } == [#"{"email":"a@b.com"}"#])
            #expect(taken.all == ["resend:films:a@b.com"])
        }

        @Test(.timeLimit(.minutes(1))) func `a refusal of the server is the failure of the call`() async throws {
            let client = Self.server(seen: Seen(), taken: Taken())
            await #expect(throws: Licensing.Client.Failure.refused(422)) {
                try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "refuse"))
            }
            await #expect(throws: Licensing.Client.Failure.refused(400)) {
                try await client.resend(product: "films", request: .init(email: .init("nobody")))
            }
        }

        @Test(.timeLimit(.minutes(1))) func `a reply that is neither an acknowledgement nor a refusal is unreadable`() async throws {
            let client = Licensing.Client(sending: HTTP.Client.answered { _ in .init(status: HTTP.Status(302)) })
            await #expect(throws: Licensing.Client.Failure.unreadable) {
                try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "x"))
            }
        }

        @Test(.timeLimit(.minutes(1))) func `an error of the client is the unreachable failure`() async throws {
            let client = Licensing.Client(sending: HTTP.Client { _ throws(HTTP.Client.Error) in throw .unreachable })
            await #expect(throws: Licensing.Client.Failure.unreachable) {
                try await client.send(product: "films", report: .init(build: "1", system: "s", summary: "x"))
            }
        }
    }
#endif
