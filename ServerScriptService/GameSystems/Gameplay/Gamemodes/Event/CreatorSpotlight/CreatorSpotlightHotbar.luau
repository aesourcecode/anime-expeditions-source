local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local GameHotbarClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameHotbarClass)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local HotbarClass = require(ServerStorage.Modules.HotbarClass)

local DefaultParameters = {
    PlacementAllowed = true,
    SlotDraggingEnabled = true,
    SlotLevels = {}
}

local CreatorSpotlightHotbar = {}
CreatorSpotlightHotbar.__index = CreatorSpotlightHotbar

type CreatorSpotlightHotbar = typeof(setmetatable({} :: {}, CreatorSpotlightHotbar))
export type Class = CreatorSpotlightHotbar & GameHotbarClass.Class

function CreatorSpotlightHotbar.new(player: Player, params: HotbarClass.Parameters?): Class
    local params: HotbarClass.Parameters = TableUtils.Merge(DefaultParameters, params or {
        MaxSlots = 10
    })
    local self = setmetatable(GameHotbarClass.new(player, params) :: any, CreatorSpotlightHotbar) :: Class
    setmetatable(CreatorSpotlightHotbar, GameHotbarClass)

    return self
end

function CreatorSpotlightHotbar.Initialize(self: Class)
    self.Replica:Subscribe(self.Player)
end

function CreatorSpotlightHotbar.GetSpotlightTeamData(self: Class, SpotlightTeam)
    local output = {}

    for slotIndex, unitInfo in SpotlightTeam do
        output[tostring(slotIndex)] = {
            Data = self:GetSpotlightUnitData(unitInfo)
        }
    end
    return output
end

function CreatorSpotlightHotbar.GetSpotlightUnitData(self: Class, unitInfo)
    return {
        Asset = unitInfo.Asset,
        Trait = unitInfo.Trait,
        Level = Information.UnitLevelInfo.MaxLevel,
        EquipmentData = unitInfo.EquipmentData
    }
end

function CreatorSpotlightHotbar.SetTeam(self: Class, SpotlightTeam)
    local teamData = self:GetSpotlightTeamData(SpotlightTeam)
    self.Replica:Set({ "Slots" }, teamData)
end

function CreatorSpotlightHotbar.SetUnitManagement(self: Class, isAllowed: boolean)
    self.Replica:Set({ "UnitManagement" }, isAllowed)
end

return CreatorSpotlightHotbar
