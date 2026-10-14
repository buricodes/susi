import Foundation

extension String {
    public init(logData: Data) {
        self = String(bytes: logData, encoding: .utf8) ?? String(bytes: logData, encoding: .isoLatin1) ?? ""
    }
}
