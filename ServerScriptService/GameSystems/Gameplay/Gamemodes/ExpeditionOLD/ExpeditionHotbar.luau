local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local ExpeditionsPotions = require(ReplicatedStorage.Shared.Information.Expeditions.Potions)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local GameHotbarClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameHotbarClass)
local HotbarClass = require(ServerStorage.Modules.HotbarClass)
local Information = require(ReplicatedStorage.Shared.Information)
local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local defaultParameters = {
    PlacementAllowed = true,
    UnitManagement = true,
    HideHitboxIndicator = false,
    HideRangeIndicator = false,
    SlotLevels = {}
}

local ExpeditionHotbar = {}
ExpeditionHotbar.__index = ExpeditionHotbar

type ExpeditionHotbar = typeof(setmetatable({} :: {}, ExpeditionHotbar))
export type Class = ExpeditionHotbar & HotbarClass.Class

function ExpeditionHotbar.new(player: Player, params: HotbarClass.Parameters?, gameId: string): Class
    local params: HotbarClass.Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self = setmetatable(GameHotbarClass.new(player, params) :: any, ExpeditionHotbar) :: Class
    setmetatable(ExpeditionHotbar, GameHotbarClass)

    self.GameId = gameId

    -- Before game has started, if player edits unit (equipment, skin, etc), update copy
    -- of unit data
    self.Maid:GiveTask(self.PlayerClass.UnitChanged:Connect(function(unitId: string)
        local gameClass = GameClass.Get(self.GameId)
        if gameClass:IsActive() then
            return
        end
        if not self:IsUnitManagementAllowed() then
            return
        end

        local slotIndex = self:GetIndexFromAssetID(unitId)
        if slotIndex then
            self:SetSlot(slotIndex, unitId)
        end
    end))

    return self
end

function ExpeditionHotbar.SetSlot(self: Class, slotIndex: HotbarClass.SlotIndex, unitId: string)
    local unitName = self.PlayerClass:GetUnitName(unitId)
    local unitInfo = Information:GetAsset(unitName)
    local unitData = self.PlayerClass:GetUnitData(unitId)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local gameClass = GameClass.Get(self.GameId)
    local _parameters = gameClass:GetParameters()

    local unitDataCopy = table.clone(unitData)
    unitDataCopy.Trait = nil
    -- unitDataCopy.Equipment = nil unitDataCopy.EquipmentData = nil

    local gamePlayer = gameClass:GetGamePlayer(self.Player)
    if not gamePlayer then
        self.Replica:Set({ "Slots", tostring(slotIndex) }, {
            ID = unitId,
            AssetType = "Unit",
            PlacementLimit = 1,
            Data = unitDataCopy
        })
        self.UnitAdded:Fire(unitId)
        return
    end

    local isTraitless = gameClass.GameModifiers:Get("Traitless")
    local trait = isTraitless and "" or unitData.Trait

    local upgrade0Stats = unitInfo.UpgradeInfo[0]
    local isFarm = (upgrade0Stats.HitboxType == "Farm") or ((upgrade0Stats.Farm or 0) > 0)
    local placementCost = upgrade0Stats.Cost

    local traitInfo = Information.Traits:GetTraitInfo(trait) or {}
    local placementLimit = (traitInfo.PlacementLimit or unitInfo.PlacementLimit)

    local farmPriceReduction = gameClass:GetExpeditionUpgradeModifier(self.PlayerClass, { "FarmPriceReduction" }) or 0
    if isFarm then
        local farmPlacementIncrease = self.PlayerClass:GetExpeditionBuildingData({ "AdditionalFarms" }, true) or 0
        placementLimit += farmPlacementIncrease
        placementCost = gamePlayer and gamePlayer:CalculateFarmCost(placementCost) or placementCost
    end

    self.Replica:Set({ "Slots", tostring(slotIndex) }, {
        ID = unitId,
        AssetType = "Unit",
        PlacementLimit = 1, --placementLimit,
        PlacementCost = placementCost,
        CostReduction = isFarm and 1 - (farmPriceReduction / 100),
        Data = unitDataCopy
    })
    self.UnitAdded:Fire(unitId)
end

function ExpeditionHotbar.GetAssetDataFromSlotIndex(self: Class, slotIndex): Types.AssetData?
    local slotData = self:GetSlotData(slotIndex) or {}
    return slotData.Data
end

function ExpeditionHotbar.OnExpeditionRepairSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local itemData = self:GetItem(itemId)

    local currentHealth = gameClass:GetBaseHealth()
    local maxHealth = gameClass:GetBaseMaxHealth()
    local repairAmount = itemData.Health
    local newHealth = math.min(currentHealth + repairAmount, maxHealth)

    if newHealth > currentHealth then
        self:IncrementItemAmount(itemId, -1)
        gameClass:SetBaseHealth(newHealth)
    else
        self.PlayerClass:SendWarning("Your payload is already fully repaired!")
    end
end

function ExpeditionHotbar.OnExpeditionStatAnvilSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    self:IncrementItemAmount(itemId, -1)
    gameClass:GivePlayersStatAnvil({ self.Player })
end

-- // Potions

-- Description: "Increases DOT damage by %sx for %s seconds."
function ExpeditionHotbar.OnExpeditionHellfirePotionSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local config = ExpeditionsPotions.ExpeditionHellfirePotion

    self:IncrementItemAmount(itemId, -1)

    local buffData = gameClass.GameUpgrades:GetBuffData({
        Stat = "DoTDamage",
        Value = (config.Multiplier - 1) * 100,
        -- Player = self.Player,
        SourceText = Information:GetAssetDisplayName("ExpeditionHellfirePotion")
    })

    buffData.Duration = config.Duration

    gameClass.GameUpgrades:ApplyBuffToUnits(buffData)
end

-- Description: "Heals %s payload HP"
function ExpeditionHotbar.OnExpeditionReconstructionPotionSelected(self: Class, itemId: string)
    local itemData = self:GetItem(itemId)
    local config = ExpeditionsPotions.ExpeditionReconstructionPotion

    itemData.Health = config.Health
    ExpeditionHotbar.OnExpeditionRepairSelected(self, itemId)
end

-- Description: "TimeStops all enemies for %s seconds"
function ExpeditionHotbar.OnExpeditionTimeStopPotionSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local config = ExpeditionsPotions.ExpeditionTimeStopPotion

    self:IncrementItemAmount(itemId, -1)

    local function timeStopEnemy(enemy)
        if not enemy or not next(enemy) or not enemy.Alive then
            return
        end
        StatusEffectClass.new(enemy, {
            EffectName = "TimeStop",
            Duration = config.Duration,
            TimeManager = gameClass.TimeManager
        }):Apply()
    end

    for _, enemy in gameClass.Enemies do
        timeStopEnemy(enemy)
    end

    local connection
    connection = gameClass.EnemyAdded:Connect(timeStopEnemy)

    task.spawn(function()
        gameClass.TimeManager:Wait(config.Duration)
        connection:Disconnect()
    end)
end
-- Description: "Makes the next hireable unit free"
function ExpeditionHotbar.OnExpeditionWealthPotionSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local gamePlayer = gameClass:GetGamePlayer(self.Player)

    self:IncrementItemAmount(itemId, -1)
    gamePlayer.FreeNextHire = (gamePlayer.FreeNextHire or 0) + 1

    gamePlayer.Replica:Set({ "FreeNextHire" }, gamePlayer.FreeNextHire)
    gameClass:FireNodeHook("RefreshHelperPricing", "Checkpoint")
end

-- Description: "Increase all unit damage by %sx for %s seconds"
function ExpeditionHotbar.OnExpeditionDestructionPotionSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local config = ExpeditionsPotions.ExpeditionDestructionPotion

    self:IncrementItemAmount(itemId, -1)

    local buffData = gameClass.GameUpgrades:GetBuffData({
        Stat = "Damage",
        Value = (config.Multiplier - 1) * 100,
        SourceText = Information:GetAssetDisplayName("ExpeditionDestructionPotion")
    })

    buffData.Duration = config.Duration

    gameClass.GameUpgrades:ApplyBuffToUnits(buffData)
end

-- Description: "Increase next dice roll by %s"
function ExpeditionHotbar.OnExpeditionLuckPotionSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local gamePlayer = gameClass:GetGamePlayer(self.Player)
    local config = ExpeditionsPotions.ExpeditionLuckPotion

    self:IncrementItemAmount(itemId, -1)
    gamePlayer.NextRollBonus = (gamePlayer.NextRollBonus or 0) + config.Amount
end

-- Description: "Change all units element to storm for %s seconds"
function ExpeditionHotbar.OnExpeditionStormPotionSelected(self: Class, itemId: string)
    local gameClass = GameClass.Get(self.GameId)
    local gamePlayer = gameClass:GetGamePlayer(self.Player)
    local config = ExpeditionsPotions.ExpeditionStormPotion

    self:IncrementItemAmount(itemId, -1)
    gamePlayer.StormPotionStacks = (gamePlayer.StormPotionStacks or 0) + 1

    if gamePlayer.StormPotionRevertThread then
        return
    end

    gamePlayer.StormPotionOriginalElements = {}
    for _, unit in gameClass:GetGamePlayerUnits() do
        local originalElement = unit:GetElement()
        gamePlayer.StormPotionOriginalElements[unit] = if originalElement == nil then false else originalElement
        unit.Replica:Set({ "Element" }, "Storm")
    end

    gamePlayer.StormPotionRevertThread = task.spawn(function()
        while gamePlayer.StormPotionStacks and gamePlayer.StormPotionStacks > 0 do
            local expireTime = gameClass.TimeManager.Time + config.Duration
            repeat
                task.wait()
            until gameClass.TimeManager.Time >= expireTime

            gamePlayer.StormPotionStacks -= 1
        end

        for unit, originalElement in gamePlayer.StormPotionOriginalElements do
            if not next(unit) then
                continue
            end
            unit.Replica:Set({ "Element" }, if originalElement == false then nil else originalElement)
        end

        gamePlayer.StormPotionRevertThread = nil
        gamePlayer.StormPotionOriginalElements = nil
        gamePlayer.StormPotionStacks = nil
    end)
end

return ExpeditionHotbar
