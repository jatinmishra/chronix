import GraphQL

/// Rejects queries that would cost far more than any real client needs.
/// Everything here runs before validation and execution.
enum QueryLimits {
    /// Bytes of query text. Values sent as variables do not count.
    static let maxLength = 16_384
    /// Brackets inside brackets. Checked on the raw text, because the parser is recursive.
    static let maxNesting = 32
    /// Field levels, e.g. `events { guests { name } }` is 3.
    static let maxDepth = 6
    /// The standard introspection query is much deeper than our own data.
    static let maxIntrospectionDepth = 20
    /// Selections in the whole document, with every fragment expanded.
    static let maxSelections = 500
    /// Root fields in one operation. Stops one request from repeating a field under many aliases.
    static let maxRootFields = 10
    /// Fields that call the OpenStreetMap geocoder. Its usage policy forbids bulk lookups.
    static let maxGeocoderFields = 1

    private static let geocoderFields: Set<String> = ["searchPlaces", "place"]
    /// Introspection lists that can be nested into each other to grow a response exponentially.
    private static let introspectionLists: Set<String> = ["fields", "inputFields", "interfaces", "possibleTypes"]

    struct Exceeded: Error {
        let message: String
    }

    static func checkText(_ query: String) throws {
        guard query.utf8.count <= maxLength else {
            throw Exceeded(message: "The query is longer than \(maxLength) bytes.")
        }

        // Skips strings and comments, where brackets have no meaning. Block strings
        // ("""…""") need their own state: a lone quote inside one does not end it.
        let text = Array(query.unicodeScalars)
        func isTripleQuote(at i: Int) -> Bool {
            i + 2 < text.count && text[i] == "\"" && text[i + 1] == "\"" && text[i + 2] == "\""
        }

        var depth = 0
        var inString = false, inBlock = false, inComment = false
        var i = 0
        while i < text.count {
            let character = text[i]
            if inComment {
                inComment = character != "\n" && character != "\r"
            } else if inBlock {
                if character == "\\", isTripleQuote(at: i + 1) {
                    i += 3 // An escaped \""" stays inside the block.
                } else if isTripleQuote(at: i) {
                    inBlock = false
                    i += 2
                }
            } else if inString {
                if character == "\\" {
                    i += 1
                } else if character == "\"" {
                    inString = false
                }
            } else {
                switch character {
                case "\"":
                    if isTripleQuote(at: i) {
                        inBlock = true
                        i += 2
                    } else {
                        inString = true
                    }
                case "#": inComment = true
                case "{", "[", "(":
                    depth += 1
                    guard depth <= maxNesting else { throw Exceeded(message: "The query is nested too deeply.") }
                case "}", "]", ")": depth -= 1
                default: break
                }
            }
            i += 1
        }
    }

    static func check(_ document: Document) throws {
        var walker = Walker()
        for case let fragment as FragmentDefinition in document.definitions {
            walker.fragments[fragment.name.value] = fragment
        }
        for case let operation as OperationDefinition in document.definitions {
            walker.rootFields = 0
            walker.geocoderFields = 0
            try walker.walk(operation.selectionSet, at: Position())
        }
    }

    private struct Position {
        var depth = 0
        var introspection = false
        var introspectionLists = 0
        var fragments: Set<String> = []
    }

    private struct Walker {
        var fragments: [String: FragmentDefinition] = [:]
        var selections = 0
        var rootFields = 0
        var geocoderFields = 0

        mutating func walk(_ set: SelectionSet, at position: Position) throws {
            for selection in set.selections {
                selections += 1
                guard selections <= maxSelections else {
                    throw Exceeded(message: "The query selects more than \(maxSelections) fields.")
                }

                if let field = selection as? GraphQL.Field {
                    try visit(field, at: position)
                } else if let inline = selection as? InlineFragment {
                    try walk(inline.selectionSet, at: position)
                } else if let spread = selection as? FragmentSpread {
                    let name = spread.name.value
                    // Cycles and unknown names are left for validation to report.
                    guard let fragment = fragments[name], !position.fragments.contains(name) else { continue }
                    var inside = position
                    inside.fragments.insert(name)
                    try walk(fragment.selectionSet, at: inside)
                }
            }
        }

        private mutating func visit(_ field: GraphQL.Field, at position: Position) throws {
            let name = field.name.value
            var inside = position
            inside.depth += 1

            if position.depth == 0 {
                rootFields += 1
                guard rootFields <= maxRootFields else {
                    throw Exceeded(message: "An operation may have at most \(maxRootFields) root fields.")
                }
                if QueryLimits.geocoderFields.contains(name) {
                    geocoderFields += 1
                    guard geocoderFields <= maxGeocoderFields else {
                        throw Exceeded(message: "Only one place lookup is allowed per request.")
                    }
                }
                inside.introspection = name == "__schema" || name == "__type"
            }

            let limit = inside.introspection ? maxIntrospectionDepth : maxDepth
            guard inside.depth <= limit else {
                throw Exceeded(message: "The query is deeper than \(limit) levels.")
            }
            if inside.introspection, introspectionLists.contains(name) {
                inside.introspectionLists += 1
                guard inside.introspectionLists <= 2 else {
                    throw Exceeded(message: "The introspection query nests too many lists.")
                }
            }

            if let set = field.selectionSet {
                try walk(set, at: inside)
            }
        }
    }
}
