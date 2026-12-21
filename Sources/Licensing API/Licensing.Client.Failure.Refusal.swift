#if API
    public import Coder
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    import HTTP_Router_JSON
    public import IETF_RFC_9110
    public import Licensing

    extension Licensing.Client.Failure: HTTP.Failure {

        public struct Refusal: Coding {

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

        public static var refusal: Refusal { Refusal() }

        public static func unreachable(_ error: any Swift.Error) -> Self { .unreachable }

        public static func unreadable(_ error: HTTP.Router.Error) -> Self { .unreadable }
    }

    extension Licensing.Client.Send: HTTP.Acknowledged {
        public static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("diagnostics")
            HTTP.Segment.Value<Swift.String>()
            HTTP.Body.json(Licensing.Diagnostics.Report.self)
        }
    }

    extension Licensing.Client.Resend: HTTP.Acknowledged {
        public static var route: HTTP.Route<Input> {
            .post
            HTTP.Segment("licenses")
            HTTP.Segment.Value<Swift.String>()
            HTTP.Segment("resend")
            HTTP.Body.json(Licensing.Resend.self)
        }
    }

    extension Licensing.Client: HTTP.Interface {}
#endif
