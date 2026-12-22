#if API
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    import HTTP_Router_JSON
    public import IETF_RFC_9110
    public import Licensing
    import Package

    extension Licensing.Client.Failure: HTTP.Failure {

        public struct Refusal: Coding {}

        public static var refusal: Refusal { Refusal() }

        public static func unreachable(_ error: any Swift.Error) -> Self { .unreachable }

        public static func unreadable(_ error: HTTP.Router.Error) -> Self { .unreadable }
    }

    extension Licensing.Client.Failure.Refusal {

        public typealias Input = HTTP.Router.Response

        public typealias Output = Licensing.Client.Failure

        public typealias Buffer = HTTP.Router.Response

        public typealias Failure = HTTP.Router.Error

        public typealias Body = Never

        public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Licensing.Client.Failure {
            guard input.status.isClientError || input.status.isServerError else {
                throw .mismatch
            }
            input.content = nil
            return .refused(input.status.code)
        }

        public func serialize(_ output: Licensing.Client.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
            guard case .refused(let code) = output else {
                throw .unprintable
            }
            buffer.status = HTTP.Status(code)
        }
    }

    extension Licensing.Client.Send: HTTP.Acknowledged {
        public static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("diagnostics")
            Package.Product.Name.segment
            HTTP.Body.json(Licensing.Diagnostics.self)
        }
    }

    extension Licensing.Client.Resend: HTTP.Acknowledged {
        public static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("licenses")
            Package.Product.Name.segment
            HTTP.Segment("resend")
            HTTP.Body.json(Licensing.Resend.self)
        }
    }

    extension Licensing.Client: HTTP.Interface {}

    extension Licensing.Client.Failure.Refusal: Swift.Sendable {}
    extension Licensing.Client.Failure.Refusal: Swift.Equatable {}
    extension Licensing.Client.Failure.Refusal: Swift.Hashable {}
#endif
