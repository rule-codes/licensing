#if Shop
    public import HTML

    extension HTML.View {
        /// The element with these declarations as its `style` attribute; a declaration without a value is left out.
        public func styled(_ declarations: KeyValuePairs<String, String?>) -> some HTML.View {
            attribute("style", declarations.compactMap { name, value in value.map { "\(name):\($0)" } }.joined(separator: ";"))
        }
    }
#endif
