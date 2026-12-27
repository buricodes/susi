import CoreModels

public enum PrefixError: UserFacingError, Equatable {
    case unsafeIdentifier(String)
    case alreadyExists(PrefixID)
    case notFound(GameID)
    case runtimeMismatch(prefix: PrefixID, expected: RuntimeID, found: RuntimeID)
    case invalidConfirmation
    case cannotCreate(path: String, reason: String)
    case cannotDelete(path: String, reason: String)
    case backupNotFound(String)
    case cannotBackUp(path: String, reason: String)
    case cannotRestore(path: String, reason: String)

    public var category: FailureCategory {
        switch self {
        case .unsafeIdentifier, .alreadyExists, .runtimeMismatch, .invalidConfirmation:
            .configurationError
        case .notFound, .cannotCreate, .cannotDelete, .backupNotFound, .cannotBackUp, .cannotRestore:
            .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .unsafeIdentifier:
            "This game's identifier cannot be used as a folder name."
        case .alreadyExists:
            "This game already has a Windows environment."
        case .notFound:
            "This game does not have a Windows environment yet."
        case .runtimeMismatch:
            "This game's Windows environment was made with a different runtime."
        case .invalidConfirmation:
            "The change was not confirmed, so nothing was changed."
        case .cannotCreate:
            "The game's Windows environment could not be created. Check that your disk has free space."
        case .cannotDelete:
            "The game's Windows environment could not be deleted."
        case .backupNotFound:
            "This backup no longer exists."
        case .cannotBackUp:
            "The game's Windows environment could not be backed up. Check that your disk has free space."
        case .cannotRestore:
            "The backup could not be restored. The Windows environment was not changed."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .unsafeIdentifier(let identifier):
            "Unsafe prefix identifier: \(identifier)"
        case .alreadyExists(let prefix):
            "Prefix \(prefix) already exists"
        case .notFound(let game):
            "No prefix for game \(game)"
        case .runtimeMismatch(let prefix, let expected, let found):
            "Prefix \(prefix) belongs to runtime \(expected), not \(found)"
        case .invalidConfirmation:
            "Confirmation request unknown or already used"
        case .cannotCreate(let path, let reason):
            "Cannot create \(path): \(reason)"
        case .cannotDelete(let path, let reason):
            "Cannot delete \(path): \(reason)"
        case .backupNotFound(let backup):
            "No backup named \(backup)"
        case .cannotBackUp(let path, let reason):
            "Cannot back up to \(path): \(reason)"
        case .cannotRestore(let path, let reason):
            "Cannot restore from \(path): \(reason)"
        }
    }
}
