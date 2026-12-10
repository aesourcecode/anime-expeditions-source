local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local Maid = require("@packages/Maid")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitPlacementUtils = require(ServerScriptService.GameSystems.UnitSystem.UnitPlacementUtils)

--[[
If this unit is not currently placed on the map:
- The next placed non-$Farm unit is immediately replaced with this unit for free
- If that unit is a $BleachCategory unit, this unit places itself next to them instead
  (Affects each player’s units independently)

If Ichigo is on the map, when this unit is upgraded:
- That unit is upgraded as well
]]

-- Unit that receives a free upgrade whenever the upgrade-bound Aizen is upgraded
local BOUND_UNIT_NAME = "IchigoVasto"

-- [gamePlayer] = the Aizen currently upgrade-bound for that player. Only one is bound at
-- a time, and it's released when that Aizen is removed (sold, replaced, or cleared by
-- Restart/Next), so the next one placed binds instead. Weak-keyed so it survives passive
-- restarts (hotbar swaps) without leaking once the game player is gone.
local upgradeBoundUnits: { [GamePlayerClass.Class]: UnitClass.Class } = setmetatable({}, { __mode = "k" }) :: any

local function hasUpgradeBoundUnit(gamePlayer: GamePlayerClass.Class): boolean
    local boundUnit = upgradeBoundUnits[gamePlayer]
    return boundUnit ~= nil and next(boundUnit) ~= nil and not boundUnit.IsDestroying
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local followOffset = CFrame.new(4, 0, 0)

    if not unit.GameStartPassive then
        return
    end

    local gameClass = unit.GameClass
    local gamePlayer: GamePlayerClass.Class = unit.GamePlayerClass
    if not gamePlayer or not gameClass then
        return
    end

    local unitData = unit:GetUnitData()
    local unitName = unitData.Asset
    local placedConnection = nil

    local isActive = true
    maid:Add(function()
        isActive = false
    end)

    -- By name, not UnitID: another copy (e.g. one acquired mid-Expedition) is a different
    -- hotbar item
    local function doesUnitExist(): boolean
        for _, units in { gamePlayer.GameUnits, gamePlayer.GameClones } do
            for _, otherUnit in units do
                if otherUnit:GetUnitName() == unitName then
                    return true
                end
            end
        end
        return false
    end

    local function isBleachUnit(unit: UnitClass.Class): boolean
        local unitTags = unit:GetTags()
        if not unitTags then
            return false
        end

        return unitTags.BleachCategory
    end

    -- Closest non-clone, non-sub, not-yet-maxed bound unit to `aizen`, owned by any
    -- player on the same map, whose upgrade is below `aizenUpgrade`
    local function findClosestUpgradeableBoundUnit(aizen: UnitClass.Class, aizenUpgrade: number): UnitClass.Class?
        local origin = aizen:GetPosition()
        local mapId = aizen:GetMapID()
        local closestUnit: UnitClass.Class? = nil
        local closestDistance = math.huge

        for _, otherGamePlayer in gameClass.GamePlayers do
            for _, otherUnit in otherGamePlayer.GameUnits do
                if not otherUnit or not next(otherUnit) or otherUnit.IsDestroying then
                    continue
                end
                if otherUnit:GetUnitName() ~= BOUND_UNIT_NAME then
                    continue
                end
                if otherUnit:GetMapID() ~= mapId then
                    continue
                end
                if otherUnit:IsClone() or otherUnit:IsSubUnit() then
                    continue
                end
                if not otherUnit:IsUpgradeable() then
                    continue
                end

                local currentUpgrade = otherUnit:GetUpgrade()
                if currentUpgrade >= aizenUpgrade then
                    continue
                end

                local nextUpgrade = currentUpgrade + 1
                if nextUpgrade > otherUnit:GetMaxUpgrade() or not otherUnit:HasUpgrade(nextUpgrade) then
                    continue
                end

                local distance = (otherUnit:GetPosition() - origin).Magnitude
                if distance < closestDistance then
                    closestDistance = distance
                    closestUnit = otherUnit
                end
            end
        end

        return closestUnit
    end

    -- Upgrade-bound portion: each level this Aizen gains also upgrades the closest
    -- non-maxed bound unit below Aizen's new level by one level, for free.
    local function bindUpgrades(placedUnit: UnitClass.Class)
        local function onUnitUpgraded(newUpgrade: number)
            if not placedUnit or not next(placedUnit) or placedUnit.IsDestroying then
                return
            end

            local targetUnit = findClosestUpgradeableBoundUnit(placedUnit, newUpgrade)
            if not targetUnit then
                return
            end

            -- The bound unit may belong to another player: its owner's cap and stats
            -- apply
            local targetGamePlayer = targetUnit.GamePlayerClass :: GamePlayerClass.Class?
            if not targetGamePlayer then
                return
            end

            local upgradeCap = gameClass.GameModifiers:GetUpgradeCap({
                Player = targetGamePlayer.Player,
                Unit = targetUnit
            })
            if upgradeCap and targetGamePlayer:GetTotalUpgradeCount() >= upgradeCap then
                return
            end

            targetUnit:UpgradeTo(targetUnit:GetUpgrade() + 1)
            targetGamePlayer:IncrementTotalUpgrades(targetUnit)
        end

        -- Owned only by the placed unit's maid: the bond lasts as long as that specific
        -- Aizen, even if this passive stops first.
        placedUnit.Maid:Add(placedUnit.Upgraded:Connect(onUnitUpgraded))
    end

    local function createAtCFrame(
        createdUnitData,
        placementCFrame: CFrame,
        selectedOnPlacement: boolean
    ): UnitClass.Class?
        return gamePlayer:CreateUnit(createdUnitData, unit:GetUnitID(), placementCFrame, true, {
            SelectedOnPlacement = selectedOnPlacement,
            IsSubUnit = false
        })
    end

    -- Adds a unit made by createAtCFrame to the game, with the hotbar slot's auto-play
    -- settings
    local function addPlacedUnit(placedUnit: UnitClass.Class)
        local slotData = nil
        local maxUpgrade = nil
        if gamePlayer:IsAutoPlayEnabled() then
            local slotIndex = gamePlayer.HotbarClass:GetIndexFromAssetID(unit:GetUnitID())
            local preset = gamePlayer:GetAutoPlayPreset()
            if slotIndex and preset then
                slotData = preset.Slots[tostring(slotIndex)] or AutoPlayUtils:GetDefaultSlot(slotIndex)
                maxUpgrade = gamePlayer:GetAutoPlaySlotMaxUpgrade(unitData, slotData)
            end
        end

        local _, consumedHotbarItem = gamePlayer:AddGameUnit(placedUnit, {
            Init = true,
            ConsumeHotbarItem = true
        })
        if consumedHotbarItem then
            isActive = false
        end

        if slotData then
            gamePlayer:ApplyAutoPlaySlotSettings(placedUnit, slotData)

            if slotData.AutoUpgrade then
                if maxUpgrade then
                    gamePlayer.AutoUpgradeLimits[placedUnit.ID :: string] = maxUpgrade
                end
                gamePlayer:ChangeUnitAutoUpgradePriority(placedUnit.ID, slotData.AutoUpgradePriority)
            end
        end

        if consumedHotbarItem and placedConnection then
            placedConnection:Disconnect()
        end

        maid:Add(function()
            if placedUnit and next(placedUnit) then
                placedUnit:Destroy()
            end
        end)
    end

    local function placeAtCFrame(
        createdUnitData,
        placementCFrame: CFrame,
        selectedOnPlacement: boolean
    ): UnitClass.Class?
        local placedUnit = createAtCFrame(createdUnitData, placementCFrame, selectedOnPlacement)
        if not placedUnit then
            return
        end

        addPlacedUnit(placedUnit)
        return placedUnit
    end

    local function replaceUnit(selectedUnit: UnitClass.Class)
        local selectedCFrame = selectedUnit:GetCFrame()
        if not selectedCFrame then
            return
        end

        -- Same bottom as the unit it replaces, so it doesn't float in place of a taller
        -- one
        local heightOffset = (
            UnitUtils:GetUnitBoundingBoxSize(unitName).Y
            - UnitUtils:GetUnitBoundingBoxSize(selectedUnit:GetUnitName()).Y
        ) / 2
        local placementCFrame = selectedCFrame * CFrame.new(0, heightOffset, 0)

        local createdUnitData = table.clone(unitData)
        createdUnitData.Asset = unitName

        -- If this unit can't be placed, the original unit stays as if this passive never
        -- triggered
        local canPlace, reason = gamePlayer:CanPlaceUnit(createdUnitData, unit:GetUnitID(), placementCFrame, true)
        if not canPlace then
            return
        end

        -- We are inside the UnitPlaced fire for selectedUnit, and AddGameUnit is still
        -- mid-way: destroying it here would leave its placement count incremented with no
        -- decrement, and hand a dead unit to the listeners that run after this one. So
        -- the replacement waits one step. ReplaceUnit only destroys selectedUnit once
        -- this unit exists, and moves anything attached to it (e.g. SkullKnight) onto
        -- this unit. Auto-upgrade skips selectedUnit until this resolves, so no yen is
        -- spent on a unit about to be swapped
        selectedUnit:SetMetaValue("PendingReplacement", true)

        task.defer(function()
            if not selectedUnit or not next(selectedUnit) or selectedUnit.IsDestroying then
                return
            end

            if
                isActive
                and not doesUnitExist()
                and gamePlayer:CanPlaceUnit(createdUnitData, unit:GetUnitID(), placementCFrame, true)
            then
                UnitPlacementUtils:ReplaceUnit(selectedUnit, function()
                    return createAtCFrame(createdUnitData, placementCFrame, true)
                end, addPlacedUnit)
            end

            -- The swap fell through and selectedUnit stays: let auto-upgrade spend on it
            -- again
            if next(selectedUnit) and not selectedUnit.IsDestroying then
                selectedUnit:SetMetaValue("PendingReplacement", nil)
            end
            if next(gamePlayer) then
                gamePlayer:ScheduleAutoPass()
            end
        end)
    end

    local function placeBesideUnit(selectedUnit: UnitClass.Class)
        local createdUnitData = table.clone(unitData)
        createdUnitData.Asset = unitName

        local placementCFrame = UnitPlacementUtils:FindPlacementNextTo(unit, selectedUnit, followOffset)
        if not placementCFrame then
            return
        end

        -- Preserve passive-only Unplaceable admission, caps and modifiers after geometry
        -- succeeds.
        if not gamePlayer:CanPlaceUnit(createdUnitData, unit:GetUnitID(), placementCFrame, true) then
            return
        end
        placeAtCFrame(createdUnitData, placementCFrame, false)
    end

    local function onUnitPlaced(selectedUnit: UnitClass.Class)
        if not isActive or doesUnitExist() then
            return
        end

        if not selectedUnit or not next(selectedUnit) or selectedUnit.IsDestroying then
            return
        end
        if selectedUnit == unit or selectedUnit:GetUnitName() == unitName then
            return
        end
        if selectedUnit:IsClone() or selectedUnit:IsSubUnit() or selectedUnit:IsFarm() then
            return
        end

        if isBleachUnit(selectedUnit) then
            placeBesideUnit(selectedUnit)
        else
            replaceUnit(selectedUnit)
        end
    end

    placedConnection = gamePlayer.UnitPlaced:Connect(onUnitPlaced)
    maid:Add(placedConnection)

    -- Binds this player's placed Aizen while none is bound, whether placed by hand or by
    -- this passive. UnitPlaced fires before AddGameUnit sets up auto-upgrade, so the bond
    -- exists before any upgrade on placement. Stays connected so the next Aizen binds
    -- once this one is gone.
    maid:Add(gamePlayer.UnitPlaced:Connect(function(placedUnit: UnitClass.Class)
        if hasUpgradeBoundUnit(gamePlayer) then
            return
        end

        if not placedUnit or not next(placedUnit) or placedUnit.IsDestroying then
            return
        end
        if placedUnit:GetUnitName() ~= unitName then
            return
        end
        if placedUnit:IsClone() or placedUnit:IsSubUnit() then
            return
        end

        upgradeBoundUnits[gamePlayer] = placedUnit
        placedUnit.Maid:Add(function()
            if upgradeBoundUnits[gamePlayer] == placedUnit then
                upgradeBoundUnits[gamePlayer] = nil
            end
        end)
        bindUpgrades(placedUnit)
    end))
end
