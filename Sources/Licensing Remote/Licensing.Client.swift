#if Remote
    public import HTTP
    public import HTTP_Client
    import HTTP_Client_Interface
    import HTTP_Router_Interface
    public import Licensing
    import Licensing_API

    extension Licensing.Client {
        public init(sending client: HTTP.Client) {
            self.init(over: client)
        }
    }
#endif
