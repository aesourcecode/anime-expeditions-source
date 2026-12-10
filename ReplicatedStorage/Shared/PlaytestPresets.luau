export type EquipmentEntry = {
    Asset: string,
    Quality: number?,
    Stats: any?,
    Passives: any?,
    Abilities: any?
}

-- Same shape as event HotbarInfo / GameHotbar.SetTeam unit rows.
export type HotbarUnit = {
    Asset: string,
    Level: number?,
    Trait: string?,
    Ascension: number?,
    Shiny: boolean?,
    MinStatPotential: (string | number)?,
    StatPotential: any?,
    EquipmentData: { [string]: EquipmentEntry? }?
}

-- Cmdr call: { "CommandName", arg1, arg2, ... } - `me` is the preset player
export type CommandCall = { string | number | boolean }

export type Preset = {
    PreCommands: { CommandCall }?,
    PostCommands: { CommandCall }?,
    SkipTutorial: boolean?,
    Hotbar: { [number]: HotbarUnit }?,
    ClearHotbar: boolean?
}

const Presets: { [string]: Preset } = {
    udi = {
        PreCommands = {
            { "SetPlayerLevel", "me", 25 }
        },
        PostCommands = {
            { "BuySkillTreeNode", "me", "Portal", "ChronoVoid" },
            { "BuySkillTreeNode", "me", "Portal", "ChronoResistance" },
            { "BuySkillTreeNode", "me", "Portal", "ChronoMoves" },
            { "BuySkillTreeNode", "me", "Portal", "ChronoWeakness" },
            { "BuySkillTreeNode", "me", "Portal", "ChronoKillCount" },
            { "BuySkillTreeNode", "me", "Portal", "ChronoResistBoth" },
            { "BuySkillTreeNode", "me", "Portal", "FactionBounties" },
            { "BuySkillTreeNode", "me", "Portal", "GuildQuests" },
            { "BuySkillTreeNode", "me", "Portal", "BountySpawnChance" },
            { "BuySkillTreeNode", "me", "Portal", "SoloHunts" },
            { "BuySkillTreeNode", "me", "Portal", "GuildQuestBuff" },
            { "BuySkillTreeNode", "me", "Portal", "CorruptedBounty" },
            { "BuySkillTreeNode", "me", "Portal", "SoloHuntBuff" },
            { "BuySkillTreeNode", "me", "Portal", "GreaterWisps" },
            { "BuySkillTreeNode", "me", "Portal", "WispBlessings" },
            { "BuySkillTreeNode", "me", "Portal", "WispBlessingOdds" },
            { "BuySkillTreeNode", "me", "Portal", "WispCurseOdds" },
            { "BuySkillTreeNode", "me", "Portal", "MinorWisps" },
            { "BuySkillTreeNode", "me", "Portal", "CurseResistance" }
        },
        SkipTutorial = true,
        ClearHotbar = true,
        Hotbar = {
            [1] = {
                Asset = "PeronaEVO",
                Level = 50,
                Trait = nil,
                EquipmentData = {
                    ["1"] = { Asset = "PeronaEquipment", Quality = 1 }
                }
            },
            [2] = {
                Asset = "BrookEVO",
                Level = 50,
                Trait = nil,
                EquipmentData = {
                    ["1"] = { Asset = "BrookEquipment", Quality = 1 }
                }
            },
            [3] = {
                Asset = "UnohanaEVO",
                Level = 50,
                Trait = nil,
                EquipmentData = {
                    ["1"] = { Asset = "UnohanaEquipment", Quality = 1 }
                }
            },
            [4] = {
                Asset = "CidEVO",
                Level = 50,
                Trait = nil,
                EquipmentData = {
                    ["1"] = { Asset = "CidEquipment", Quality = 1 }
                }
            },
            [5] = {
                Asset = "AlucardEVO",
                Level = 50,
                Trait = nil,
                EquipmentData = {
                    ["1"] = { Asset = "AlucardEquipment", Quality = 1 }
                }
            }
        }
    }
}

local function getNames(): { string }
    local names = {}
    for name in Presets do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

return {
    Presets = Presets,
    GetNames = getNames
}
