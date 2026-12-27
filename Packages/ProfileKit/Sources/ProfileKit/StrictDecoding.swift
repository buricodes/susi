struct AnyCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }

    init(intValue: Int) {
        self.stringValue = "\(intValue)"
        self.intValue = intValue
    }
}

extension Decoder {
    func container<Key: CodingKey & CaseIterable>(strictlyKeyedBy type: Key.Type) throws
        -> KeyedDecodingContainer<Key>
    {
        let allowed = Set(Key.allCases.map(\.stringValue))
        let present = try container(keyedBy: AnyCodingKey.self).allKeys
        if let unknown = present.first(where: { !allowed.contains($0.stringValue) }) {
            throw ProfileValidationError.unknownField(FieldPath.describe(codingPath + [unknown]))
        }
        return try container(keyedBy: type)
    }
}

enum FieldPath {
    static func describe(_ path: [any CodingKey]) -> String {
        path.reduce(into: "") { result, key in
            if let index = key.intValue {
                result += "[\(index)]"
            } else {
                result += result.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
    }
}
