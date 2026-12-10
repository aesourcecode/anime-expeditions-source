--[[

UnitTrialsCore

Builds trial definitions from the public UnitTrials module's children. Display-name
fallbacks resolve the completed Information aggregate only when needed.

--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Information"):WaitForChild("Maps"))
local GameModifiers = require(Shared:WaitForChild("Information"):WaitForChild("GameModifiers"))
const Resolver = require("./Resolver")
const publicModule = Shared:WaitForChild("Information"):WaitForChild("UnitTrials")

type GameModifier = keyof<typeof(GameModifiers.List)>
export type TrialTeam = { TrialUnitInfo }
export type TrialInfo = {
    TrialUnit: string,
    DisplayName: string?,
    FeaturedEquipment: string?,
    Description: string?,
    ShowInTrialList: boolean?,
    IsSpecialEntry: boolean?,
    FillEmptySlots: boolean?,
    RequiredUnit: string?,
    Enabled: boolean?,
    UnavailableMessage: string?,
    -- Forces every trial equipment roll to this quality (0-1) instead of a random roll.
    TrialEquipmentQuality: number?,

    TeamPreset: TrialTeam,
    GameModifiers: {
        [GameModifier]: any
    },
    EnemyResistances: {
        [string]: number
    }
}
export type TrialUnitInfo = {
    Asset: string,
    Trait: string,
    Equipment: { string },
    UseOwnedUnit: boolean?,
    TrialEquipment: { [string]: string }?
}

export type TrialOption = {
    ShowInTrialList: boolean?,
    TrialUnit: string,
    Gamemode: string,
    DisplayName: string,
    Description: string?,
    FeaturedEquipment: string?,
    SortOrder: number,
    Update: number?,
    RequiresQuest: boolean,
    RequiredUnit: string?,
    Enabled: boolean,
    UnavailableMessage: string?
}

local UnitTrials = {}

local contentDefinitions = {}
for _, child in publicModule:GetChildren() do
    if child:IsA("ModuleScript") then
        contentDefinitions[child.Name] = require(child)
    end
end

function UnitTrials:MergeDefinitions(sheetDefinitions)
    local merged = table.clone(sheetDefinitions)
    for name, definition in contentDefinitions do
        if merged[name] == nil then
            merged[name] = definition
        end
    end
    return merged
end

UnitTrials.Info = UnitTrials:MergeDefinitions({})

function UnitTrials:GetTrialInfo(unitName: string): TrialInfo
    return UnitTrials.Info[unitName]
end

-- Every owned-unit slot is also an entry requirement.
function UnitTrials:GetRequiredUnits(trialUnit: string): { string }
    local info = self:GetTrialInfo(trialUnit) or {}
    local required, seen = {}, {}
    local function add(asset)
        if not asset or seen[asset] then
            return
        end
        seen[asset] = true
        table.insert(required, asset)
    end
    add(info.RequiredUnit)
    for _, unit in info.TeamPreset or {} do
        if unit.UseOwnedUnit then
            add(unit.Asset)
        end
    end
    table.sort(required)
    return required
end

function UnitTrials:GetTrialMapData(unitName: string)
    return Maps:GetMapData("Trial", unitName)
end

function UnitTrials:RequiresQuest(trialUnit: string): boolean
    local trialInfo = self:GetTrialInfo(trialUnit)
    return not trialInfo or not trialInfo.IsSpecialEntry
end

local function IsCustomName(name: string?, trialUnit: string): boolean
    return type(name) == "string" and name ~= "" and name ~= trialUnit
end

function UnitTrials:GetDisplayName(trialUnit: string, unitDisplayName: string?): string
    local trialInfo = self:GetTrialInfo(trialUnit) or {}
    local mapData = self:GetTrialMapData(trialUnit) or {}
    if IsCustomName(trialInfo.DisplayName, trialUnit) then
        return trialInfo.DisplayName
    end
    if IsCustomName(mapData.DisplayName, trialUnit) then
        return mapData.DisplayName
    end
    if type(unitDisplayName) == "string" and unitDisplayName ~= "" and unitDisplayName ~= trialUnit then
        return unitDisplayName
    end

    const Information = Resolver.get()
    local assetInfo = Information:GetAsset(trialUnit)
    local assetDisplayName = assetInfo and assetInfo.DisplayName
    if type(assetDisplayName) == "string" and assetDisplayName ~= "" and assetDisplayName ~= trialUnit then
        return assetDisplayName
    end
    return ""
end

local function createOption(trialUnit: string, mapData, trialInfo: TrialInfo, defaultSortOrder: number): TrialOption
    return {
        TrialUnit = trialUnit,
        Gamemode = mapData.Gamemode or "Trial",
        DisplayName = UnitTrials:GetDisplayName(trialUnit),
        Description = trialInfo.Description or mapData.Description,
        ShowInTrialList = trialInfo.ShowInTrialList == true,
        FeaturedEquipment = trialInfo.FeaturedEquipment or mapData.FeaturedEquipment,
        SortOrder = mapData.SortOrder or defaultSortOrder,
        Update = mapData.Update,
        RequiresQuest = UnitTrials:RequiresQuest(trialUnit),
        RequiredUnit = trialInfo.RequiredUnit,
        Enabled = trialInfo.Enabled ~= false
    }
end

local function sortOptions(options: { TrialOption })
    table.sort(options, function(a, b)
        if a.SortOrder == b.SortOrder then
            return a.TrialUnit < b.TrialUnit
        end
        return a.SortOrder < b.SortOrder
    end)
end

-- Call after sheet sync and map loading; refresh on their existing change signals.
function UnitTrials:GetTrialOptions(parentTrialUnit: string): { TrialOption }
    local options: { TrialOption } = {}
    local trialMaps = Maps.MapData.Trial or {}

    for trialUnit, mapData in trialMaps do
        if trialUnit ~= parentTrialUnit and mapData.ParentTrialUnit ~= parentTrialUnit then
            continue
        end

        local trialInfo = self:GetTrialInfo(trialUnit)
        if not trialInfo then
            continue
        end

        table.insert(options, createOption(trialUnit, mapData, trialInfo, trialUnit == parentTrialUnit and 1 or 2))
    end

    sortOptions(options)
    return options
end

-- Special entry trials can be entered without first obtaining a unit quest. Only enabled
-- trials whose map data reached this client are returned.
function UnitTrials:GetSpecialTrialOptions(): { TrialOption }
    local options: { TrialOption } = {}
    local trialMaps = Maps.MapData.Trial or {}

    for trialUnit, mapData in trialMaps do
        local trialInfo = self:GetTrialInfo(trialUnit)
        if
            not trialInfo
            or not (trialInfo.IsSpecialEntry or trialInfo.ShowInTrialList)
            or trialInfo.Enabled == false
        then
            continue
        end

        table.insert(options, createOption(trialUnit, mapData, trialInfo, 2))
    end

    sortOptions(options)
    return options
end

return UnitTrials
