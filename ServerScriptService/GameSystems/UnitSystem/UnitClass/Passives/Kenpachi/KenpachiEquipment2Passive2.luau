local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    The Nameless Butcher EX
    - This unit won't accept any external support
    - After {1} $Takedowns, enter Berserk for 15 seconds:
        - Increase DMG by {2}%
        - Decrease SPA by {3}%
        - Apply $Dismember on every attack
    - Whenever this unit is stunned, it enters Berserk. Berserk entered this way sets
      the $Dismember factor to {4}% and Demonic Presence size to {5}%

    Overrides KenpachiPassive4 (sheet Overrides column).
]]

local BERSERK_DURATION = 15
-- Reuses KenpachiPassive4's Berserk transformation so the existing visuals play.
local BERSERK_TRANSFORMATION = "KenpachiPassive4"
-- Same attribute as KenpachiPassive4, read by other units' passives ($UnohanaPassive2).
local BERSERK_ATTRIBUTE = "KenpachiBerserk"
-- Dismember's factor is its movement slow ("Speed Scaling" on the StatusEffects sheet,
-- 0.15 by default).
local DISMEMBER_FACTOR_KEY = "SpeedScaling"
-- Buffs with the "Game" source come from the game, not another unit, so they are still
-- accepted.
local BLOCK_GAME_BUFFS = false

return function(unit: UnitClass.Class, parameters: { [any]: any }, maid: Maid.Class)
    local unitAny = unit :: any
    local takedowns = parameters[1] or 25
    local damageMulti = if parameters[2] then parameters[2] / 100 else 0.5
    local spaMulti = if parameters[3] then parameters[3] / 100 else 0.15
    local stunDismemberFactor = if parameters[4] then parameters[4] / 100 else 0.2
    local stunPresenceSize = if parameters[5] then parameters[5] / 100 else 0.65

    -- No external support: refuse every non-debuff buff that another unit applies.
    maid:Add(unit:BeforeBuffReceived(function(data: UnitClass.BuffReceiveData)
        if data.Canceled or data.IsDebuff then
            return
        end

        local source: any = data.Source
        if source == unit or source == unit.ID then
            return
        end
        if source == "Game" and not BLOCK_GAME_BUFFS then
            return
        end

        data.Canceled = true
        data.CancelReason = script.Name
    end))

    -- Takedown counter
    local newCounter = unitAny:GetCounter(script.Name, {
        DisplayName = "Takedowns",
        MaxValue = takedowns,
        FillGradient = "Secret",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    maid:Add(unit.Takedown:Connect(function()
        newCounter:Add(1)
    end))

    local berserkMaid = Maid.new()
    maid:Add(berserkMaid)

    local function addBuff(stat: string, value: number)
        local buff = unit:ApplyBuff(unit, {
            Stat = stat,
            Value = value,
            Type = "Multiply",

            Duration = BERSERK_DURATION,
            SourceText = "$" .. script.Name
        })
        if buff then
            berserkMaid:Add(buff)
        end
    end

    local function endBerserk()
        newCounter:Resume()
        berserkMaid:Destroy()
        unit.Transformed:Fire(nil)
    end

    local function enterBerserk(fromStun: boolean)
        -- Re-entering restarts Berserk; the stun variant replaces the takedown variant.
        berserkMaid:Destroy()
        if not fromStun then
            newCounter:Empty()
        end
        newCounter:Pause()

        unit.Transformed:Fire(nil)
        unit.Transformed:Fire(BERSERK_TRANSFORMATION)

        -- Cleared however Berserk ends: timing out, re-entering, the unit being removed
        -- or its passives refreshing
        unit:SetAttribute(BERSERK_ATTRIBUTE, true)
        berserkMaid:Add(function()
            if next(unit) and unit:IsActive() then
                unit:SetAttribute(BERSERK_ATTRIBUTE, nil)
            end
        end)

        addBuff("Damage", damageMulti)
        addBuff("SPA", -spaMulti)

        local dismemberParams = if fromStun then { [DISMEMBER_FACTOR_KEY] = stunDismemberFactor } else nil
        berserkMaid:Add(unit:BeforeDamageDealt(function(damageInfo: Types.DamageInfo): Types.DamageInfo?
            local info = damageInfo :: any
            if not info.Enemy then
                return nil
            end
            if info.AttackType == "Extra" or info.AttackType == "Zone" then
                return nil
            end

            unitAny:ApplyStatusEffect(info.Enemy, "Dismember", dismemberParams)
            return nil
        end))

        -- Demonic Presence is KenpachiPassive1's zone, exposed on the unit by that
        -- passive.
        if fromStun then
            local zone = unitAny.DemonsPresenceZone
            if zone and next(zone) then
                local previousSize = zone:GetSizeMultiplier()
                zone:SetProperty("SizeMultiplier", stunPresenceSize)
                berserkMaid:Add(function()
                    if next(zone) then
                        zone:SetProperty("SizeMultiplier", previousSize)
                    end
                end)
            else
                warn(`[{script.Name}] Demons Presence zone not found; is KenpachiPassive1 active?`)
            end
        end

        berserkMaid:Add(unit.TimeManager:delay(BERSERK_DURATION, endBerserk))
    end

    maid:Add(newCounter.Maxed:Connect(function()
        enterBerserk(false)
    end))

    maid:Add(unit.Stunned:Connect(function()
        enterBerserk(true)
    end))
end
