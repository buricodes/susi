import CoreModels

public enum ProfileRules {
    public static let supportedSchemaVersion = 1
    public static let maximumFileBytes = 65_536
    public static let profileIDLength = 3...64
    public static let displayNameMaximum = 120
    public static let pathMaximum = 512
    public static let argumentCountMaximum = 32
    public static let argumentLengthMaximum = 256
    public static let environmentValueMaximum = 256
    public static let issueSummaryMaximum = 200
    public static let shortTextMaximum = 64
    public static let testRecordFolder = "test-records/"
    public static let programOverrideMaximum = 16
    public static let programArgumentsMaximum = 16

    public static let environmentAllowlist: Set<String> = ["WINEESYNC", "WINEMSYNC"]
    public static let dependencyAllowlist = Set(WindowsComponentID.allCases.map(\.rawValue))
    public static let dllAllowlist: Set<String> = ["d3d9", "d3d10core", "d3d11", "dxgi"]
    public static let workaroundAllowlist = Set(WorkaroundID.allCases.map(\.rawValue))
}
