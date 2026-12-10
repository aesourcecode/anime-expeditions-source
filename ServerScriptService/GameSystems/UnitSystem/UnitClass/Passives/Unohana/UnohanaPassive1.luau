local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnohanaKit = require(script.Parent.UnohanaKit)

--[[
Can't Fear Your Own Sword

If a unit in range is afflicted with a $StatusEffect or $Debuff:
- $Cleanse that unit

When this unit performs a $Cleanse, for all allies in range:
- +{1}% Damage for {2} seconds
- This buff is doubled for $BleachCategory units

At the same time, for this unit:
- +{3}% Damage for {4} seconds
- This buff is doubled if cleansing $KenpachiEVO

Local Cooldown: {5}s
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local allyDamage = parameters[1] and parameters[1] / 100 or 0.15
    local allyDuration = parameters[2] or 30
    local selfDamage = parameters[3] and parameters[3] / 100 or 0.25
    local selfDuration = parameters[4] or 45
    local cooldown = parameters[5] or 5

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local isActive = true
    local checkQueued = false
    local lastCleanseTime = -math.huge

    -- One buff per ally (its value only depends on the ally), and one per value for this
    -- unit, so a weaker cleanse never cuts a stronger buff short. Same StackIds: only the
    -- strongest counts
    local allyBuffs: { [UnitClass.Class]: UnitClass.Buff } = {}
    local selfBuffs: { [number]: UnitClass.Buff } = {}
    local trackedUnits: { [UnitClass.Class]: Maid.Class } = {}

    local function applyDamageBuff(
        target: UnitClass.Class,
        value: number,
        duration: number,
        stackId: string
    ): UnitClass.Buff?
        return unit:ApplyBuff(target, {
            Stat = "Damage",
            Type = "Multiply",
            Value = value,
            Duration = duration,
            StackId = stackId,
            SourceText = "$" .. script.Name
        })
    end

    local function destroyBuff(buff: UnitClass.Buff?)
        if buff and next(buff) then
            buff:Destroy()
        end
    end

    -- Allies in range when the $Cleanse happens; leaving range later doesn't end the buff
    local function buffAllies(cleansedKenpachi: boolean)
        for _, ally in PassiveUtils:GetUnitsInRange(unit) do
            if not PassiveUtils:IsValidUnit(ally) or ally.IsDestroying then
                continue
            end
            -- A clone's stats come from its original, which is buffed itself
            if ally:IsClone() then
                continue
            end

            local tags = ally:GetTags()
            local value = if tags and tags.BleachCategory then allyDamage * 2 else allyDamage

            destroyBuff(allyBuffs[ally])
            allyBuffs[ally] = applyDamageBuff(ally, value, allyDuration, UnohanaKit.StackIds.AllyDamage)
        end

        local value = if cleansedKenpachi then selfDamage * 2 else selfDamage
        destroyBuff(selfBuffs[value])
        selfBuffs[value] = applyDamageBuff(unit, value, selfDuration, UnohanaKit.StackIds.SelfDamage)
    end

    -- Debuffs and cleansable stuns, plus $UnohanaPassive2's uncleansable stun on
    -- Kenpachi. True if anything was removed
    local function cleanse(otherUnit: UnitClass.Class): boolean
        local cleansed = false

        for _, buff in table.clone(otherUnit.ReceivedBuffs) do
            if buff and next(buff) and buff:IsDebuff() then
                buff:Destroy()
                cleansed = true
            end
        end

        if otherUnit:CleanseStun(UnohanaKit.IsSkill3Stunned(otherUnit)) then
            cleansed = true
        end
        return cleansed
    end

    local queueCheck: () -> ()

    -- Cleanses every afflicted unit in range at once (not this unit); that counts as one
    -- $Cleanse. Nothing removed (e.g. only uncleansable stuns): no buffs and no cooldown
    local function tryCleanse()
        if unit.TimeManager.Time - lastCleanseTime < cooldown then
            return
        end

        local cleansedAny = false
        local cleansedKenpachi = false

        for _, otherUnit in PassiveUtils:GetUnitsInRange(unit) do
            if not PassiveUtils:IsValidUnit(otherUnit) or otherUnit.IsDestroying then
                continue
            end
            if not cleanse(otherUnit) then
                continue
            end

            cleansedAny = true
            if UnohanaKit.IsKenpachiEVO(otherUnit) then
                cleansedKenpachi = true
            end
        end

        if not cleansedAny then
            return
        end

        lastCleanseTime = unit.TimeManager.Time
        -- Catches units afflicted during the cooldown
        maid.CooldownEnded = unit.TimeManager:Delay(cooldown, queueCheck)
        buffAllies(cleansedKenpachi)
    end

    -- Deferred: Stun sets its own timer after Stunned fires, and a buff is still being
    -- received during BuffReceived, so neither is cleansed from inside its event
    function queueCheck()
        if checkQueued then
            return
        end
        checkQueued = true

        task.defer(function()
            checkQueued = false
            if not isActive or not next(unit) or unit.IsDestroying then
                return
            end
            tryCleanse()
        end)
    end

    local function untrackUnit(otherUnit: UnitClass.Class)
        local unitMaid = trackedUnits[otherUnit]
        if unitMaid then
            trackedUnits[otherUnit] = nil
            unitMaid:Destroy()
        end
        allyBuffs[otherUnit] = nil
    end

    local function trackUnit(otherUnit: UnitClass.Class)
        if otherUnit == unit or trackedUnits[otherUnit] then
            return
        end
        if not PassiveUtils:IsValidUnit(otherUnit) then
            return
        end

        local unitMaid = Maid.new()
        trackedUnits[otherUnit] = unitMaid

        unitMaid:Add(otherUnit.Stunned:Connect(queueCheck))
        unitMaid:Add(otherUnit.BuffReceived:Connect((function(buff)
            if not buff or not next(buff) or not buff:IsDebuff() then
                return
            end
            queueCheck()
        end) :: (UnitClass.Buff, UnitClass.Class) -> ()))
    end

    for _, otherUnit in gameClass:GetGamePlayerUnits() do
        trackUnit(otherUnit)
    end
    maid:Add(gameClass.UnitAdded:Connect(trackUnit))
    maid:Add(gameClass.UnitRemoved:Connect(untrackUnit))

    -- Units already afflicted when they come into range
    local rangeMaid = PassiveUtils:ConnectUnitsInRange(
        unit,
        nil,
        (function()
            queueCheck()
        end) :: (UnitClass.Class) -> ()
    )
    if rangeMaid then
        maid:Add(rangeMaid)
    end

    queueCheck()

    -- Removing this unit (or disabling its passives) ends the buffs it gave
    maid:Add(function()
        isActive = false

        for _, unitMaid in trackedUnits do
            unitMaid:Destroy()
        end
        table.clear(trackedUnits)

        for _, buff in allyBuffs do
            destroyBuff(buff)
        end
        table.clear(allyBuffs)

        for _, buff in selfBuffs do
            destroyBuff(buff)
        end
        table.clear(selfBuffs)
    end)
end
