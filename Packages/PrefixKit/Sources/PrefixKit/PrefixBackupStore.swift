import CoreModels
import Foundation
import PersistenceKit

struct PrefixBackupStore {
    static let folderName = "backups"
    static let recordName = "backup"
    static let compressedExtension = "lzfse"

    let prefixFolder: URL
    let wineprefix: URL

    private var backupsFolder: URL {
        prefixFolder.appending(path: Self.folderName, directoryHint: .isDirectory)
    }

    func create(at date: Date, copying fileNames: [String]) throws -> PrefixBackup {
        let backup = PrefixBackup(id: TimestampFolderName.make(for: date), createdAt: date)
        let folder = backupsFolder.appending(path: backup.id, directoryHint: .isDirectory)
        do {
            try FileManager.default.createDirectory(at: backupsFolder, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            for name in fileNames where FileManager.default.fileExists(atPath: wineprefix.appending(path: name).path) {
                let contents = try Data(contentsOf: wineprefix.appending(path: name))
                try (contents as NSData).compressed(using: .lzfse).write(to: compressedFile(named: name, in: folder))
            }
            try JSONDocumentStore(directory: folder).save(
                PrefixBackupRecord(createdAt: date), named: Self.recordName)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw PrefixError.cannotBackUp(path: folder.path, reason: "\(error)")
        }
        return backup
    }

    func list() throws -> [PrefixBackup] {
        guard FileManager.default.fileExists(atPath: backupsFolder.path) else {
            return []
        }
        let folders = try FileManager.default.contentsOfDirectory(
            at: backupsFolder, includingPropertiesForKeys: nil)
        let backups = try folders.compactMap { folder in
            try JSONDocumentStore(directory: folder).load(PrefixBackupRecord.self, named: Self.recordName).map {
                PrefixBackup(id: folder.lastPathComponent, createdAt: $0.createdAt)
            }
        }
        return backups.sorted { $0.id > $1.id }
    }

    func restore(_ backup: PrefixBackup, copying fileNames: [String]) throws {
        guard let component = SafePathComponent(backup.id) else {
            throw PrefixError.unsafeIdentifier(backup.id)
        }
        let folder = backupsFolder.appending(path: component.value, directoryHint: .isDirectory)
        do {
            let restored = try fileNames.compactMap { name -> (String, Data)? in
                let file = compressedFile(named: name, in: folder)
                guard FileManager.default.fileExists(atPath: file.path) else {
                    return nil
                }
                return (name, try (Data(contentsOf: file) as NSData).decompressed(using: .lzfse) as Data)
            }
            for (name, contents) in restored {
                try contents.write(to: wineprefix.appending(path: name), options: .atomic)
            }
        } catch {
            throw PrefixError.cannotRestore(path: folder.path, reason: "\(error)")
        }
    }

    private func compressedFile(named name: String, in folder: URL) -> URL {
        folder.appending(path: "\(name).\(Self.compressedExtension)")
    }
}
