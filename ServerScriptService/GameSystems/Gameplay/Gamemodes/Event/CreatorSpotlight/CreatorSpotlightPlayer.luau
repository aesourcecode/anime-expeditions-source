local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local Information = require(ReplicatedStorage.Shared.Information)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Nodes = require(ReplicatedStorage.Nodes)
local SpotlightHotbar =
    require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Event.CreatorSpotlight.CreatorSpotlightHotbar)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local SpotlightPlayer = {}
SpotlightPlayer.__index = SpotlightPlayer

type SpotlightPlayer = typeof(setmetatable(
    {} :: {
        HotbarClass: SpotlightHotbar.Class
    },
    SpotlightPlayer
))
export type Class = SpotlightPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

local EventInfo = require(ReplicatedStorage.Shared.Information.Events.CreatorSpotlight)

local Units = {}

function SpotlightPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, SpotlightPlayer) :: Class
    setmetatable(SpotlightPlayer, GamePlayerClass)
    return self
end

function SpotlightPlayer.RegisterHotbar(self: Class)
    return GamePlayerClass.RegisterHotbar(self, SpotlightHotbar)
end

function SpotlightPlayer.GetAutoPlaySlotPlacementLimit(self: Class, unitData: Types.UnitData, slotData: {}): number?
    local parameters = self.GameClass:GetParameters()
    if parameters.Gamemode ~= "Event" or parameters.EventId ~= "CreatorSpotlight" then
        self:WarnWrongPlacementGamemode("CreatorSpotlight")
        return GamePlayerClass.GetAutoPlaySlotPlacementLimit(self, unitData, slotData)
    end
    if UnitUtils:IsUnitNameFarm(unitData.Asset) then
        return GamePlayerClass.GetAutoPlaySlotPlacementLimit(self, unitData, slotData)
    end

    local placementLimit = tonumber(slotData.PlacementLimit)
    if not placementLimit or placementLimit <= -1 then
        return
    end
    return math.floor(placementLimit)
end

function SpotlightPlayer.SetupLootPlan(self: Class)
    local Update = Information.Update
    for unitId, unitInfo in Information.Units do
        if (unitInfo.Update or 0) > (Update or 0) or unitInfo.Hidden then
            continue
        end

        Units[unitInfo.Rarity] = Units[unitInfo.Rarity] or {}
        table.insert(Units[unitInfo.Rarity], unitId)
    end
end

function SpotlightPlayer.GetRandomUnit(self: Class)
    local rarityPlan = LootPlan.newSingle()
    rarityPlan:AddLootFromTable(EventInfo:GetRarityChances())

    local rarity = rarityPlan:GetRandomLoot()
    if not Units[rarity] or #Units[rarity] <= 0 then
        self:SetupLootPlan()
    end

    return Units[rarity][math.random(1, #Units[rarity])]
end

function SpotlightPlayer.GetMockUnitData(self: Class, unitName: string?)
    if not unitName then
        unitName = self:GetRandomUnit()
    end

    local unitInfo = Information:GetAsset(unitName)
    local random = Random.new()

    local baseChance = Information.BannerInfo.BaseShinyChance / 100
    local boost = self.PlayerClass:GetGameShinyBoost()
    local roll = random:NextNumber()
    local boostedChance = baseChance * (1 + boost)
    local shiny = roll <= boostedChance

    local statPotential = {
        Damage = Information.StatPotential:RollStatPotential(),
        Range = Information.StatPotential:RollStatPotential(),
        SPA = Information.StatPotential:RollStatPotential()
    }

    local trait = nil
    if not self.GameClass.GameModifiers:Get("Traitless") then
        trait = Nodes.ROLL_TRAIT_MIN_RARITY:InvokeSelf("Rare")
    end
    local equipment = {}
    for slotIndex, equipmentData in Information.Equipment:GiveUnitGuaranteedEquipment(unitName) do
        equipment[tostring(slotIndex)] = equipmentData
    end

    return {
        Asset = unitName,
        Level = Information.UnitLevelInfo.MaxLevel,
        MaxPlacements = 1,
        Id = unitName,
        StatPotential = statPotential,
        EquipmentData = equipment,
        Shiny = shiny,
        MockUnit = true,
        Trait = trait,
        IsHelper = true
    }
end

function SpotlightPlayer.CanPlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?
): (boolean, string?)
    local parameters = self.GameClass:GetParameters()
    if parameters.Gamemode ~= "Event" or parameters.EventId ~= "CreatorSpotlight" then
        self:WarnWrongPlacementGamemode("CreatorSpotlight")
        return GamePlayerClass.CanPlaceUnit(self, unitData, unitId, placementCFrame, forcePlace)
    end
    if unitId then
        -- Reject if this is already a real unit or a queued phantom
        local existing = self:GetUnitsFromUnitID(unitId, true)
        if #existing > 0 then
            return false, "MaxPlacement"
        end
    end
    return GamePlayerClass.CanPlaceUnit(self, unitData, unitId, placementCFrame, forcePlace)
end

function SpotlightPlayer.IsPlacementLimitAllowed(self: Class, unitName: string, unitData: {}?): boolean
    local parameters = self.GameClass:GetParameters()
    if parameters.Gamemode ~= "Event" or parameters.EventId ~= "CreatorSpotlight" then
        self:WarnWrongPlacementGamemode("CreatorSpotlight")
        return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
    end
    if UnitUtils:IsUnitNameFarm(unitName) then
        return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
    end
    return true
end

return SpotlightPlayer
