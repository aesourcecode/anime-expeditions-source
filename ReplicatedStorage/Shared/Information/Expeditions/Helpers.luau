local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)

local Units = require(ReplicatedStorage.Shared.Information.Units)

local Helpers = {}

export type HelperData = typeof(Helpers.List.TestHelper1)

-- Return's a random helper
function Helpers:GetRandom(amount: number, random: Random)
    return TableUtils.GetRandomUnique(TableUtils.Keys(self.List), amount, nil, random)
end

-- Return's list of x amount of unique helpers
function Helpers:GetRandomUnique(count: number?, list: {}?, exclusion: {}?, seed: number?, random: Random?): { string }
    return TableUtils.GetRandomUnique(list or self.List, count, exclusion, random or Random.new(seed))
end

Helpers.StoreCount = 3 -- It requires parts in the maps.
Helpers.TraitMinRarity = "Rare"
Helpers.MinEquipmentChance = 20
Helpers.MinTwoEquipmentChance = 10

Helpers.BasePrice = 1000
Helpers.UnitRarities = { "Mythic", "Exclusive", "Secret" }
Helpers.UnitWhitelist = { "Rukia", "Ichiraku", "HimmelTheHero", "Utahime" }

Helpers.List = {}

local function hasDamagingDOT(unitData): boolean
    for _, upgInfo in (unitData.UpgradeInfo or {}) do
        if upgInfo.StatusEffects and (upgInfo.DoTDamage or 0) > 0 then
            return true
        end
    end

    return false
end

function Helpers.UpdateList()
    local Information = require(ReplicatedStorage.Shared.Information) :: {}
    local Update = Information.Update

    Helpers.List = {}

    for unitId, unitData in Units do
        local inRarityList = table.find(Helpers.UnitRarities, unitData.Rarity)
        local inWhitelist = table.find(Helpers.UnitWhitelist, unitId)

        if not inRarityList and not inWhitelist then
            continue
        end

        -- Do not use this unit if it has an evolution
        if Information.Evolutions and Information.Evolutions:GetFirstEvolvedUnit(unitId) then
            continue
        end

        if (unitData.Update or 0) > (Update or 0) or unitData.Hidden then
            continue
        end

        Helpers.List[unitId] = {
            Asset = unitId,
            Level = Information.UnitLevelInfo.MaxLevel,
            MaxPlacements = 1,
            Shiny = false,
            Trait = nil,
            IsDot = hasDamagingDOT(unitData),
            StatPotential = {
                Damage = {
                    Potential = "C",
                    Range = 0
                },
                Range = {
                    Potential = "C",
                    Range = 0
                },
                SPA = {
                    Potential = "C",
                    Range = 0
                }
            }
        }
    end
end

Nodes.INFORMATION_LOADED:Connect(GeneralUtils:GetDeferredCallback(Helpers.UpdateList, 0.1))
Nodes.ASSET_INFO_LOADED:Connect(GeneralUtils:GetDeferredCallback(Helpers.UpdateList, 0.1))

return Helpers
