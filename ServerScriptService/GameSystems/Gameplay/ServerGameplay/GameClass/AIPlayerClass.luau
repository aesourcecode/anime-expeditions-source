local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local replicaToken = ReplicaService.Token("AIPlayerData")

local AIPlayerClass = {}
AIPlayerClass.__index = AIPlayerClass

export type Parameters = {
    Units: { [string]: Types.UnitData }?,
    StartingYen: number?,
    GameID: string?,
    MapID: string?,
    GameClass: any,
    TimeManager: TimeManager.Class?,
    Name: string?
}

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        TimeManager: TimeManager.Class,

        Name: string,
        Units: { [string]: Types.UnitData },
        GameUnits: { [string]: UnitClass.Class },
        GameClass: any,
        MapID: string?,

        YenChanged: Signal.Signal<number>,

        Maid: Maid.Class
    },
    AIPlayerClass
))

function AIPlayerClass.new(params: Parameters): Class
    assert(params and params.GameClass, "AIPlayerClass.new: params.GameClass is required")

    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                Yen = params.StartingYen or 0,
                PlacementCounts = {},
                AutoUpgradePaused = false,

                TotalUnitsPlaced = 0,
                TotalYenGained = 0,
                TotalYenSpent = 0,
                TotalTakedowns = 0,
                TotalDamage = 0,

                GameID = params.GameID,
                ID = nil
            }
        }),

        Name = params.Name or "AIPlayer",
        TimeManager = params.TimeManager or params.GameClass.TimeManager,

        Units = params.Units or {},
        GameUnits = {},
        GameClass = params.GameClass,
        MapID = params.MapID,

        YenChanged = Signal.new(),

        Maid = Maid.new()
    }, AIPlayerClass)

    self.Replica:Set({ "ID" }, tostring(self.Replica.Id))

    if not self.TimeManager then
        self.TimeManager = TimeManager.new()
        self.Maid:GiveTask(self.TimeManager)
    end

    return self
end

function AIPlayerClass.SetUnits(self: Class, units: { [string]: Types.UnitData })
    self.Units = units
end

function AIPlayerClass.GetYen(self: Class): number
    return self.Replica.Data.Yen
end

function AIPlayerClass.SetYen(self: Class, amount: number)
    self.Replica:Set({ "Yen" }, amount)
    self.YenChanged:Fire(amount)
end

function AIPlayerClass.AddYen(self: Class, amount: number?)
    local amt = amount or 0
    local new = self.Replica.Data.Yen + amt
    self.Replica:Set({ "Yen" }, new)
    self.Replica:Set({ "TotalYenGained" }, self.Replica.Data.TotalYenGained + amt)
    self.YenChanged:Fire(new)
end

function AIPlayerClass.RemoveYen(self: Class, amount: number?)
    local amt = amount or 0
    local new = math.max(self.Replica.Data.Yen - amt, 0)
    self.Replica:Set({ "Yen" }, new)
    self.Replica:Set({ "TotalYenSpent" }, self.Replica.Data.TotalYenSpent + amt)
    self.YenChanged:Fire(new)
end

function AIPlayerClass.HasSufficientYen(self: Class, amount: number): boolean
    return self:GetYen() >= amount
end

function AIPlayerClass.GetWaveIncome(self: Class): { [UnitClass.Class]: number }
    local unitIncomes = {}

    for _, gameUnit in self.GameUnits do
        unitIncomes[gameUnit] = gameUnit:GetWaveIncome()
    end
    return unitIncomes
end

function AIPlayerClass.GetUnitPlacementCount(self: Class, unitName: string): number
    return self.Replica.Data.PlacementCounts[unitName] or 0
end

function AIPlayerClass.IncrementUnitPlacementCount(self: Class, unitName: string)
    local count = self:GetUnitPlacementCount(unitName)
    self.Replica:Set({ "PlacementCounts", unitName }, count + 1)
end

function AIPlayerClass.DecrementUnitPlacementCount(self: Class, unitName: string)
    local count = self:GetUnitPlacementCount(unitName)
    local new = count - 1
    if new > 0 then
        self.Replica:Set({ "PlacementCounts", unitName }, new)
    else
        self.Replica:Set({ "PlacementCounts", unitName }, nil)
    end
end

function AIPlayerClass.IsPlacementLimitAllowed(self: Class, unitName: string): boolean
    local unitInfo = Information:GetAsset(unitName)
    if not unitInfo then
        return false
    end
    local placementCount = self:GetUnitPlacementCount(unitName)
    local limit = unitInfo.PlacementLimit or math.huge
    return placementCount < limit
end

function AIPlayerClass.GetPlacementCFrame(self: Class, unitName: string): CFrame? end

function AIPlayerClass.TryPlacingUnit(self: Class, unitId: string, forcePlace: boolean?)
    local unitData = self.Units[unitId]
    if not unitData then
        return nil, "InvalidUnit"
    end

    local unitInfo = Information:GetAsset(unitData.Asset)
    if not unitInfo then
        return nil, "NoUnitInfo"
    end

    if not self:IsPlacementLimitAllowed(unitData.Asset) then
        return nil, "MaxPlacement"
    end

    local placementCFrame = self:GetPlacementCFrame(unitId)
    if not placementCFrame then
        return nil, "InvalidPosition"
    end

    local assetName = unitData.Asset
    local extraData = { GameID = self.Replica.Data.GameID, MapID = self.MapID }
    if not forcePlace and not UnitUtils:IsPlacementAllowed(assetName, placementCFrame, extraData) then
        return nil, "InvalidPosition"
    end

    local canPlace, modReason = self.GameClass.GameModifiers:CanPlaceUnit({
        Player = nil,
        UnitName = assetName,
        UnitID = unitId,
        PlacementCFrame = placementCFrame,
        GameID = self.Replica.Data.GameID,
        MapID = self.MapID
    })
    if not canPlace then
        return nil, modReason
    end

    local placementCost = unitInfo.UpgradeInfo and unitInfo.UpgradeInfo[0] and unitInfo.UpgradeInfo[0].Cost or 0
    if not self:HasSufficientYen(placementCost) then
        return nil, "InsufficientYen"
    end
    self:RemoveYen(placementCost)

    local unit = UnitClass.new({
        Owner = nil,
        CFrame = placementCFrame,
        UnitData = unitData,
        UnitID = unitId,
        SkinName = unitData.Skin,

        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,

        GameID = self.Replica.Data.GameID,
        MapID = self.MapID,
        TimeManager = self.TimeManager
    })

    self.GameUnits[unit.ID] = unit
    self.Maid:GiveTask(unit)
    self:IncrementUnitPlacementCount(assetName)
    self.Replica:Set({ "TotalUnitsPlaced" }, self.Replica.Data.TotalUnitsPlaced + 1)

    unit.Maid:GiveTask(unit.DealtDamage:Connect(function(dealtDamage: number, enemy)
        if enemy and enemy.Sandbox then
            return
        end
        self.Replica:Set({ "TotalDamage" }, self.Replica.Data.TotalDamage + dealtDamage)
    end))
    unit.Maid:GiveTask(unit.Takedown:Connect(function(eliminations: number, enemy)
        if enemy and enemy.Sandbox then
            return
        end
        self.Replica:Set({ "TotalTakedowns" }, self.Replica.Data.TotalTakedowns + eliminations)
    end))

    unit.Maid:GiveTask(function()
        self.GameUnits[unit.ID] = nil
        self:DecrementUnitPlacementCount(assetName)
    end)

    unit:Initialize()
    self.GameClass:ReplicateUnit(unit)

    return unit
end

function AIPlayerClass.TryPlacingRandomUnit(self: Class, forcePlace: boolean?)
    local eligible = {}
    for unitId, unitData in self.Units do
        local assetName = unitData.Asset
        local unitInfo = Information:GetAsset(assetName)
        if not unitInfo then
            continue
        end

        local cost = unitInfo.UpgradeInfo and unitInfo.UpgradeInfo[0] and unitInfo.UpgradeInfo[0].Cost or 0
        if not self:HasSufficientYen(cost) then
            continue
        end
        if not self:IsPlacementLimitAllowed(assetName) then
            continue
        end

        table.insert(eligible, unitId)
    end

    if #eligible == 0 then
        return nil
    end

    local chosen = eligible[math.random(1, #eligible)]
    return self:TryPlacingUnit(chosen, forcePlace)
end

function AIPlayerClass.UpgradeUnit(self: Class, gameUnitId: string, targetUpgrade: number): boolean?
    local unit: UnitClass.Class = self.GameUnits[gameUnitId]
    if not unit then
        return
    end
    if not unit:IsUpgradeable() then
        return
    end

    local currentUpgrade = unit:GetUpgrade()
    local finalTarget = targetUpgrade or (currentUpgrade + 1)

    local availableYen = self:GetYen()
    local totalCost = 0
    local reachedUpgrade = currentUpgrade

    for upgrade = currentUpgrade + 1, finalTarget do
        if not unit:HasUpgrade(upgrade) then
            break
        end

        local cost = unit:GetUpgradeCost(upgrade)
        if not cost or availableYen < totalCost + cost then
            break
        end

        totalCost += cost
        reachedUpgrade = upgrade
    end

    if reachedUpgrade == currentUpgrade then
        return
    end

    self:RemoveYen(totalCost)
    unit:UpgradeTo(reachedUpgrade)

    return true
end

function AIPlayerClass.TryUpgradingAllUnits(self: Class)
    for gameUnitId in self.GameUnits do
        self:UpgradeUnit(gameUnitId)
    end
end

function AIPlayerClass.SellUnit(self: Class, gameUnitId: string)
    local unit = self.GameUnits[gameUnitId]
    if not unit then
        return
    end
    if not unit:IsSellable() then
        return
    end

    local sellValue = unit:GetSellValue()
    unit:Destroy()
    self:AddYen(sellValue)
end

function AIPlayerClass.Reset(self: Class, newParams: { StartingYen: number? }?)
    for _, unit in self.GameUnits do
        unit:Destroy()
    end
    table.clear(self.GameUnits)

    self.Replica:SetValues({}, {
        Yen = newParams and newParams.StartingYen or 0,
        PlacementCounts = {},
        TotalYenGained = 0,
        TotalYenSpent = 0,
        TotalUnitsPlaced = 0,
        TotalTakedowns = 0,
        TotalDamage = 0
    })
end

function AIPlayerClass.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return AIPlayerClass
