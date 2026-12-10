local MusicInfo = {}

-- If music starts playing when a variant was playing, new music will play at the
-- variant's TimePosition.
MusicInfo.Variants = {
    LobbyMusic = "LobbyMusic",
    LobbyNightMusic = "LobbyMusic",
    ExpeditionLobbyMusic = "ExpeditionLobbyMusic",
    ExpeditionLobbyNightMusic = "ExpeditionLobbyMusic",

    TraitReroll_Default = "TraitReroll",
    TraitReroll_Unbound = "TraitReroll",
    TraitReroll_Draconic = "TraitReroll",
    TraitReroll_Forsaken = "TraitReroll",
    TraitReroll_Primordial = "TraitReroll"
}

MusicInfo.Pools = {
    ["Lobby"] = {
        "LobbyMusic"
    },
    ["LobbyNight"] = {
        "LobbyNightMusic"
    },
    ["ExpeditionLobby"] = {
        "ExpeditionLobbyMusic"
    },
    ["ExpeditionLobbyNight"] = {
        "ExpeditionLobbyNightMusic"
    },
    ["VillainLobbyMusic"] = {
        "VillainLobbyMusic"
    },
    ["SummerLobbyMusic"] = {
        "SummerLobbyMusic"
    },
    ["HalloweenLobbyMusic"] = {
        "HalloweenLobbyMusic"
    },

    -- Story
    ["Dressrosa"] = {
        "DressrosaMusic"
    },
    ["FlowerForest"] = {
        "FlowerForestMusic" --"No Return"
    },
    ["SchoolGrounds"] = {
        "SchoolGroundsMusic"
    },
    ["FairyKingForest"] = {
        "FairyKingForestMusic"
    },
    ["KingsTomb"] = {
        "KingsTombMusic",
        "KingsTombMusic2"
    },
    ["WestCity"] = {
        "WestCityMusic"
    },
    ["RedLake"] = {
        "RedLakeMusic"
    },
    ["FlamingMonastery"] = {
        "FlamingMonasteryMusic"
    },
    ["HuecoMundo"] = {
        "HuecoMundoMusic"
    },

    -- Event
    ["KaijuEvent"] = {
        "KaijuEventMusic"
    },

    -- Raids
    ["SpiritCity"] = {
        "SpiritCityMusic"
    },

    ["HillOfSwords"] = {
        "RedLakeMusic"
    },

    -- Boss Rush
    ["BeniBossRush"] = {
        "BeniBossRushMusic"
    },

    -- Rifts
    ["StarrkRift"] = {
        "StarrkRiftMusic"
    },

    -- Portals
    ["EnelPortalMap"] = {
        "EnelPortalMapMusic"
    },

    -- Expeditions
    ["SchoolGroundsExpedition"] = {
        "SchoolGroundsMusic"
    },
    ["FlowerForestExpedition"] = {
        "FlowerForestMusic"
    },
    ["DressrosaExpedition"] = {
        "DressrosaMusic"
    },
    ["WestCityExpedition"] = {
        "WestCityMusic2"
    },

    -- Villain Invasion
    ["VillainInvasion"] = {
        "VillainInvasionMusic"
    },

    -- Summer Fishing
    ["Summer2026Event"] = {
        "Summer2026EventMusic"
    },

    ["SoulFurnace"] = {
        "SoulFurnaceMusic"
    },

    -- Menu
    ["TraitReroll"] = {
        "TraitReroll_Default",
        "TraitReroll_Unbound",
        "TraitReroll_Draconic",
        "TraitReroll_Forsaken",
        "TraitReroll_Primordial"
    },

    ["None"] = {}
}

-- Returns whether the specified music names are variants
function MusicInfo:IsVariant(nameA: string, nameB: string): boolean
    local variantA = MusicInfo.Variants[nameA]
    local variantB = MusicInfo.Variants[nameB]
    return variantA and variantA == variantB
end

return MusicInfo
