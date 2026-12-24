enum SteamTwins {
    static let appIDs = [
        "A Plague Tale: Innocence": 752_590,
        "ABZU": 384_190,
        "Among Us": 945_360,
        "ARK: Survival Evolved": 346_110,
        "BioShock: Legacy Edition": 409_710,
        "BioShock 2: Legacy Edition": 409_720,
        "BioShock Infinite: Legacy Edition": 8870,
        "Control": 870_780,
        "Dead Cells": 588_650,
        "DEATHLOOP": 1_252_330,
        "Frostpunk": 323_190,
        "Ghostrunner 2": 2_144_740,
        "Grand Theft Auto V": 271_590,
        "Grand Theft Auto V Enhanced": 3_240_220,
        "HITMAN": 236_870,
        "HITMAN 3": 1_659_040,
        "Hogwarts Legacy": 990_080,
        "PAYDAY 2": 218_620,
        "Sable": 757_310,
        "Sifu": 2_138_710,
        "The Long Dark": 305_620,
    ]

    static func appID(for title: String) -> Int? {
        appIDs[title] ?? PopularGames.all.first { $0.isOnEpic && $0.title == title }?.appID
    }
}
