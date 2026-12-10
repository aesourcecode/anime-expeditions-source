local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)

local BaseBuilding = {}
BaseBuilding.__index = BaseBuilding

export type Class = {
    Player: Player,
    PlayerClass: PlayerClasses.Class,
    BuildingName: string,
    BuildingInfo: {},
    Maid: Maid.Class,

    Initialize: (self: Class) -> (),
    Destroy: (self: Class) -> (),
    GetBuildingData: (self: Class) -> (),
    GetUpgradeLevel: (self: Class) -> (),
    OnUpgraded: (self: Class, newUpgrade: number) -> ()
}

function BaseBuilding.new(player: Player, buildingName: string)
    local self = setmetatable({
        Player = player,
        PlayerClass = PlayerClasses[player],
        BuildingName = buildingName,
        BuildingInfo = Information.Expeditions:GetBuildingInfo(buildingName),
        Maid = Maid.new()
    }, BaseBuilding)

    return self
end

function BaseBuilding.GetRewardSource(self: Class): Types.RewardSource
    return {
        SourceType = "ExpeditionBuilding",
        SourceSku = self.BuildingName
    }
end

function BaseBuilding.Initialize(self: Class) end

function BaseBuilding.OnUpgraded(self: Class, newUpgrade: number) end

function BaseBuilding.GetBuildingData(self: Class): Types.ExpeditionBuilding?
    if not self.PlayerClass or not next(self.PlayerClass) then
        return
    end
    return self.PlayerClass:GetExpeditionBuildingData(self.BuildingName) or {}
end

function BaseBuilding.GetUpgradeLevel(self: Class): number?
    if not self.PlayerClass or not next(self.PlayerClass) then
        return
    end
    return self.PlayerClass:GetExpeditionBuildingUpgrade(self.BuildingName)
end

function BaseBuilding.IsFunctionUnlocked(self: Class, functionName: string): boolean?
    if not self.PlayerClass or not next(self.PlayerClass) then
        return
    end

    local upgrade = self.PlayerClass:GetExpeditionBuildingUpgrade(self.BuildingName)
    local functions = self.BuildingInfo.Functions or {}
    local functionInfo = functions[functionName] or {}
    local requiredUpgrade = functionInfo.RequiredUpgrade or 1
    return upgrade >= requiredUpgrade
end

function BaseBuilding.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return BaseBuilding
