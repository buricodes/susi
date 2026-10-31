import CoreModels
import Foundation
import LaunchKit
import Testing

struct ClientSetupTests {
    static let all = [SteamClient.setup, RockstarLauncher.setup, EpicGamesLauncher.setup]

    @Test(arguments: all)
    func downloadsOnlyFromItsOwnHostOverHTTPS(client: ClientSetup) throws {
        let address = try #require(URL(string: client.installerAddress))
        #expect(address.scheme == "https")
        #expect(client.installerHosts == [try #require(address.host())])
    }

    @Test(arguments: all)
    func isRecognisedAsAStoreClient(client: ClientSetup) {
        #expect(ClientSetup.isClient(client.gameID))
    }

    @Test func gamesAreNotStoreClients() {
        #expect(!ClientSetup.isClient(GameID("red-dead-redemption-2")))
    }

    @Test func epicInstallsQuietlyFromAWindowsInstallerPackage() throws {
        let address = try #require(URL(string: EpicGamesLauncher.setup.installerAddress))
        #expect(address.pathExtension == "msi")
        #expect(EpicGamesLauncher.setup.silentInstall == ["/qn"])
    }

    @Test func epicGetsWineMonoForItsOnlineServicesInstaller() {
        #expect(EpicGamesLauncher.setup.components == [.wineMono])
        #expect(SteamClient.setup.components.isEmpty)
    }
}
