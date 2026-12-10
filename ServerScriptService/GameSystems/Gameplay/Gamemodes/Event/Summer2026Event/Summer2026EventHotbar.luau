local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local GameHotbarClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameHotbarClass)

local DefaultParameters = {
    PlacementAllowed = true,
    SlotDraggingEnabled = true,
    SlotLevels = {}
}

local Summer2026EventHotbar = {}
Summer2026EventHotbar.__index = Summer2026EventHotbar

type Summer2026EventHotbar = typeof(setmetatable({} :: {}, Summer2026EventHotbar))
export type Class = Summer2026EventHotbar & GameHotbarClass.Class

setmetatable(Summer2026EventHotbar, GameHotbarClass)

function Summer2026EventHotbar.new(player: Player, params)
    local params: GameHotbarClass.Parameters = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable(GameHotbarClass.new(player, params) :: any, Summer2026EventHotbar)
    self.GameClass = params and params.GameClass
    return self
end

function Summer2026EventHotbar.HideFullyPlacedSlot(self: Class, unitId: string)
    local slotIndex = self:GetIndexFromAssetID(unitId)
    if not slotIndex then
        return
    end
    self.Replica:Set({ "Slots", tostring(slotIndex) }, nil)
end

-- Hotbar Slot Selection
function Summer2026EventHotbar.ApplyExpeditionTome(
    self: Class,
    unit: UnitClass.Class,
    itemId: string,
    traitName: string
)
    if not GameHotbarClass.ApplyExpeditionTome(self, unit, itemId, traitName) then
        return false
    end
    self.PlayerClass:IncrementFishItemsUsed(1)
    return true
end

function Summer2026EventHotbar.ApplyEquipmentTome(
    self: Class,
    unit: UnitClass.Class,
    itemId: string,
    equipmentData: {},
    freeIndex: number
)
    if not GameHotbarClass.ApplyEquipmentTome(self, unit, itemId, equipmentData, freeIndex) then
        return false
    end
    self.PlayerClass:IncrementFishItemsUsed(1)
    return true
end

-- Fish4: Consume to create a traitless copy of the selected unit’s base version at the
-- same upgrade level. Farm unit caps still apply.
function Summer2026EventHotbar.OnFish4Selected(self: Class, itemId: string)
    local gameClass = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(self.Player)
    local gamePlayer = gameClass:GetGamePlayer(self.Player)
    local itemData = self:GetItem(itemId)
    local attemptId = gameClass.AttemptID
    local function isCurrentSelection(unit)
        return next(self) ~= nil
            and next(gameClass) ~= nil
            and gameClass.AttemptID == attemptId
            and self.GameClass == gameClass
            and self:HasItem(itemId)
            and unit ~= nil
            and next(unit) ~= nil
            and not unit.IsDestroying
    end

    local assetInfo = Information:GetAsset("Fish4")
    local displayName = assetInfo.DisplayName

    local UnitSelectionClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitSelection)
    local UnitPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitPlacement)
    self.Maid.Selection = UnitSelectionClass.new({
        Title = `Create {displayName}'s Unit Copy`,
        Description = `Select a unit to create {displayName}'s Copy!`,
        Player = self.Player,
        GameClass = gameClass,

        OnVerifyResponse = function(unit)
            if unit:IsClone() then
                self.PlayerClass:SendWarning("You can't apply this to a summoned unit!")
                return false
            end
            local unitName = unit:GetUnitName()
            if unitName == "SkullKnight" or unitName == "SkullKnightEVO" then
                self.PlayerClass:SendWarning("You can't copy this unit because this unit is unplaceable by itself!")
                return false
            end
        end,
        OnResponse = function(unit: UnitClass.Class?)
            if not unit or not isCurrentSelection(unit) then
                return
            end

            self.Maid.Selection = nil

            local unitData = table.clone(unit:GetUnitData())
            unitData.Trait = nil
            unitData.MirrorCopy = true

            local placementInput = UnitPlacementClass.new({
                Player = self.Player,
                GameClass = self.GameClass,
                UnitData = unitData
            } :: UnitPlacementClass.Parameters)
            self.Maid.UnitPlacement = placementInput :: any

            local inputValue: CFrame? = placementInput:WaitForResponse()
            if not inputValue or not isCurrentSelection(unit) then
                return
            end

            local cloneUnit = gamePlayer:PlaceUnit(unitData, nil, inputValue, true, nil, { FreePlacement = true })
            if not cloneUnit then
                self.PlayerClass:SendWarning("Couldn't place that unit!")
                return
            end

            self:IncrementItemAmount(itemId, -1)
            cloneUnit:SetUpgrade(unit:GetUpgrade() or 0)
        end
    } :: UnitSelectionClass.Parameters) :: {}
end

-- Fish6: Consume to temporarily boost a unit’s damage, attack speed, and range. Its
-- effects can stack up to a limit.
function Summer2026EventHotbar.OnFish6Selected(self: Class, itemId: string)
    local gameClass = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(self.Player)
    local itemData = self:GetItem(itemId)
    local attemptId = gameClass.AttemptID
    local function isCurrentSelection(unit)
        return next(self) ~= nil
            and next(gameClass) ~= nil
            and gameClass.AttemptID == attemptId
            and self.GameClass == gameClass
            and self:HasItem(itemId)
            and unit ~= nil
            and next(unit) ~= nil
            and not unit.IsDestroying
    end

    local assetInfo = Information:GetAsset("Fish6")
    local displayName = assetInfo.DisplayName

    local UnitSelectionClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitSelection)
    self.Maid.Selection = UnitSelectionClass.new({
        Title = `Apply {displayName} Buff`,
        Description = `Select a unit to apply {displayName} Buff to!`,
        Player = self.Player,
        GameClass = gameClass,

        OnVerifyResponse = function(unit)
            if not isCurrentSelection(unit) then
                return false
            end

            if unit:IsClone() then
                self.PlayerClass:SendWarning("You can't apply this to a summoned unit!")
                return false
            end

            if (unit:GetMetaValue("Fish6") or 0) >= 5 then
                self.PlayerClass:SendWarning("This unit has the maximum buffs applied!")
                return false
            end
        end,
        OnResponse = function(unit)
            if not isCurrentSelection(unit) then
                return
            end
            if unit:IsClone() or (unit:GetMetaValue("Fish6") or 0) >= 5 then
                return
            end

            self:IncrementItemAmount(itemId, -1)
            unit:SetMetaValue("Fish6", (unit:GetMetaValue("Fish6") or 0) + 1)

            local DURATION = 90
            local delayedThread = unit.TimeManager:Delay(DURATION, function()
                unit:SetMetaValue("Fish6", (unit:GetMetaValue("Fish6") or 0) - 1)
            end)
            unit.Maid:Add(delayedThread)

            unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = 0.33,
                Duration = DURATION,
                SourceText = `{displayName}`
            })

            unit:ApplyBuff(unit, {
                Stat = "Range",
                Type = "Multiply",
                Value = 0.05,
                Duration = DURATION,
                SourceText = `{displayName}`
            })

            unit:ApplyBuff(unit, {
                Stat = "SPA",
                Type = "Multiply",
                Value = -0.05,
                Duration = DURATION,
                SourceText = `{displayName}`
            })
        end
    } :: UnitSelectionClass.Parameters) :: {}
end

function Summer2026EventHotbar.OnSummerSharktoothConchSelected(self: Class, itemId: string)
    local success, reason = self.GameClass:ActivateTempestHorde(self.Player)
    if not success then
        self.PlayerClass:SendWarning(reason or "Can't use that now.")
        return
    end

    self:IncrementItemAmount(itemId, -1)
end

-- Any Normal Fish: Grants Sand Dollars when consumed.
local SandDollarAmounts = {
    Rare = { 5, 10 },
    Epic = { 8, 15 },
    Legendary = { 13, 20 },
    Mythic = { 15, 30 },
    Exclusive = { 25, 40 },
    Secret = { 35, 50 }
}

function Summer2026EventHotbar.ConsumeFish(self: Class, asset: string)
    local assetInfo = Information:GetAsset(asset)
    local rarity = assetInfo.Rarity or "Rare"
    local range: { number } = SandDollarAmounts[rarity]
    local randomAmount = math.random(range[1], range[2])

    local summerFishingEvent = Nodes.EVENT_GET:InvokeSelf("SummerFishingEvent")
    local amount = (summerFishingEvent and summerFishingEvent:GetActive())
            and summerFishingEvent:GetBoostedAmount(self.Player, randomAmount)
        or randomAmount

    -- if summerFishingEvent and summerFishingEvent:GetActive() then amount +=
    -- summerFishingEvent:GrantAdditionalCurrency(self.Player) end

    local gamePlayer = self.GameClass and self.GameClass:GetGamePlayer(self.Player)
    if gamePlayer then
        gamePlayer:AddRewardDrop({ Asset = "SummerCurrency", Amount = amount }, { SourceType = "Summer2026Event" })
    end
end

return Summer2026EventHotbar
