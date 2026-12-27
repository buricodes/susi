import Foundation

public struct ProfileCatalogue: Sendable {
    public struct Rejection: Sendable, Equatable {
        public let file: String
        public let reason: String
    }

    public let profiles: [ValidatedProfile]
    public let rejections: [Rejection]

    public init(profiles: [ValidatedProfile], rejections: [Rejection] = []) {
        self.profiles = profiles
        self.rejections = rejections
    }

    public static func load(from folder: URL, validator: ProfileValidator) -> ProfileCatalogue {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        var profiles: [ValidatedProfile] = []
        var rejections: [Rejection] = []
        for file in files.filter({ $0.pathExtension == "json" }).sorted(by: { $0.path < $1.path }) {
            do {
                profiles.append(try validator.validate(Data(contentsOf: file)))
            } catch {
                rejections.append(Rejection(file: file.lastPathComponent, reason: "\(error)"))
            }
        }
        return ProfileCatalogue(profiles: profiles, rejections: rejections)
    }

    public var programArguments: [String: [String]] {
        profiles.reduce(into: [:]) { merged, profile in
            merged.merge(profile.document.launch?.programArguments ?? [:]) { first, _ in first }
        }
    }

    public func profile(matchingSHA256 fingerprint: String) -> ValidatedProfile? {
        let wanted = fingerprint.lowercased()
        return profiles.first { profile in
            (profile.document.identifiers?.executableSHA256 ?? []).contains { $0.lowercased() == wanted }
        }
    }

    public func profile(matchingSteamAppID appID: Int) -> ValidatedProfile? {
        profiles.first { $0.document.identifiers?.steamAppId == appID }
    }
}
