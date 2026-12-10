local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local BrookKit = require(script.Parent.BrookKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Ever-Travelling Superstar: This unit can switch between two melodies.

If the closest unit is a $OnePieceCategory unit, switch to the $BrookMelody1: For this
unit:
- +{1}% Damage
- +{2}% Critical Chance
- +{3}% Critical Damage
- Inflict $DeepFreeze on attack
- $DeepFreeze: Immobilizes enemies for {4}s. $OnePieceCategory units deal +{5}% damage to
  enemies afflicted with $DeepFreeze

If the closest unit is not a $OnePieceCategory unit, switch to $BrookMelody2:
- This unit stops attacking For all units in range:
- +{6}% Damage
- +{7}% Range
- +{8}% Critical Chance

"The closest unit" is the closest of any player's units anywhere on the map (see
BrookKit.IsCountedUnit), checked again whenever a unit is placed, moved or removed. Alone
on the map, he plays Hero's Melody ($BrookMelody1), so he still fights. A unit in range of
two Brooks playing Brew's Melody ($BrookMelody2) gets each buff once.

Hero's Melody freezes after the hit lands, so the hit that freezes an enemy doesn't count
as hitting a frozen one ($DeepFreeze's damage bonus, $BrookPassive3). A frozen enemy is
left as it is, not frozen again. Brew's Melody cuts the attack in progress and any queued
follow-up ($BrookPassive3's Ice Hell) too.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local heroDamage = parameters[1] and parameters[1] / 100 or 0.35
    local heroCritChance = parameters[2] or 25
    local heroCritDamage = parameters[3] or 25
    local deepFreezeDuration = parameters[4] or 2
    -- {5}, DeepFreeze's One Piece damage bonus, is read by BrookKit.InflictDeepFreeze
    local brewDamage = parameters[6] and parameters[6] / 100 or 0.15
    local brewRange = parameters[7] and parameters[7] / 100 or 0.1
    local brewCritChance = parameters[8] or 20

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local isActive = true
    local melody: string? = nil

    -- // Hero's Melody
    local heroText = "$" .. BrookKit.Melodies.Hero
    local heroBuffs = {
        {
            Value = heroDamage,
            Slot = PassiveUtils:SelfBuffSlot(unit, maid, { Stat = "Damage", Type = "Multiply", SourceText = heroText })
        },
        {
            Value = heroCritChance,
            Slot = PassiveUtils:SelfBuffSlot(unit, maid, { Stat = "CritChance", Type = "Add", SourceText = heroText })
        },
        {
            Value = heroCritDamage,
            Slot = PassiveUtils:SelfBuffSlot(unit, maid, { Stat = "CritDamage", Type = "Add", SourceText = heroText })
        }
    }

    maid:Add(unit:AfterDamageDealt(function(damageInfo)
        if melody ~= BrookKit.Melodies.Hero or not BrookKit.IsAttackHit(damageInfo) then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        BrookKit.InflictDeepFreeze(unit, enemy, deepFreezeDuration)
    end))

    -- // Brew's Melody
    local refreshBrewAura = BrookKit.ConnectAura(
        unit,
        maid,
        "$" .. BrookKit.Melodies.Brew,
        (
                function()
                    if melody ~= BrookKit.Melodies.Brew then
                        return {}
                    end
                    return {
                        {
                            Stat = "Damage",
                            Type = "Multiply",
                            Value = brewDamage,
                            StackId = BrookKit.StackIds.BrewDamage
                        },
                        { Stat = "Range", Type = "Multiply", Value = brewRange, StackId = BrookKit.StackIds.BrewRange },
                        {
                            Stat = "CritChance",
                            Type = "Add",
                            Value = brewCritChance,
                            StackId = BrookKit.StackIds.BrewCritChance
                        }
                    }
                end
            ) :: (UnitClass.Class) -> { UnitClass.BuffParams }
    )

    -- // Switching What the melody playing holds besides buffs: Hero's shown DeepFreeze,
    -- Brew's paused attack loop
    local melodyMaid = Maid.new()
    maid:Add(melodyMaid)

    local function play(newMelody: string)
        melody = newMelody
        melodyMaid:DoCleaning()

        local isHero = newMelody == BrookKit.Melodies.Hero
        for _, heroBuff in heroBuffs do
            heroBuff.Slot:Set(if isHero then heroBuff.Value else 0)
        end
        refreshBrewAura()

        if isHero then
            melodyMaid:Add(unit:ShowStatusEffect(BrookKit.DeepFreeze, { Duration = deepFreezeDuration }))
            return
        end

        unit:PauseAttackLoop()
        unit:StopAttack()
        unit:ClearQueuedAttacks()
        melodyMaid:Add(function()
            if PassiveUtils:IsValidUnit(unit) then
                unit:ResumeAttackLoop()
            end
        end)
    end

    local function update()
        local closest = BrookKit.GetClosestUnit(unit)
        local newMelody = if not closest or BrookKit.IsOnePiece(closest)
            then BrookKit.Melodies.Hero
            else BrookKit.Melodies.Brew

        if newMelody ~= melody then
            play(newMelody)
        end
    end

    -- Deferred, so a burst of placements and moves only picks once
    local updateQueued = false
    local function queueUpdate()
        if updateQueued then
            return
        end
        updateQueued = true

        task.defer(function()
            updateQueued = false
            if not isActive or not PassiveUtils:IsValidUnit(unit) or unit.IsDestroying then
                return
            end
            update()
        end)
    end

    -- [otherUnit] = its CFrameChanged connection
    local trackingMaid = Maid.new()
    maid:Add(trackingMaid)

    local function trackUnit(otherUnit: UnitClass.Class)
        if otherUnit == unit or trackingMaid[otherUnit :: {}] then
            return
        end
        if not PassiveUtils:IsValidUnit(otherUnit) then
            return
        end

        trackingMaid[otherUnit :: {}] = otherUnit.CFrameChanged:Connect(queueUpdate)
        queueUpdate()
    end

    local function untrackUnit(otherUnit: UnitClass.Class)
        trackingMaid[otherUnit :: {}] = nil
        queueUpdate()
    end

    for _, otherUnit in gameClass:GetGamePlayerUnits() do
        trackUnit(otherUnit)
    end
    maid:Add(gameClass.UnitAdded:Connect(trackUnit))
    maid:Add(gameClass.UnitRemoved:Connect(untrackUnit))
    maid:Add(unit.CFrameChanged:Connect(queueUpdate))

    maid:Add(function()
        isActive = false
    end)

    update()
end
