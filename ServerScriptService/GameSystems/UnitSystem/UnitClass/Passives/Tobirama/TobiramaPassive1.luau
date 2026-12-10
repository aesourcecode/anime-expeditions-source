local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds:

- Spawn a $ShadowClone within this unit's range (Capacity: {2})

$ShadowClone:

- Has {3}% of this unit's current damage
- Disappears after {4} attacks

For each $ShadowClone currently on the map:

- Increase this unit's damage by {5}%
- Increase this unit's range by {6}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local cloneInterval = parameters[1] or 10
    local cloneCapacity = parameters[2] or 3
    local cloneDamage = parameters[3] and parameters[3] / 100 or 0.5
    local cloneAttackLimit = parameters[4] or 3
    local damageIncrease = parameters[5] and parameters[5] / 100 or 0.1
    local rangeIncrease = parameters[6] and parameters[6] / 100 or 0.1

    local random = Random.new()
    local activeClones = {}
    local buffs = {}

    local function getCloneCount(): number
        local cloneCount = 0

        for _, clone in activeClones do
            if clone and next(clone) then
                cloneCount += 1
            end
        end
        return cloneCount
    end

    local function updateBuff(stat: string, value: number)
        local buff = buffs[stat]

        if value <= 0 then
            if buff and next(buff) then
                buff:Destroy()
            end
            buffs[stat] = nil
            return
        end

        if buff and next(buff) then
            buff:SetValue(value)
            return
        end

        local newBuff = unit:ApplyBuff(unit, {
            Stat = stat,
            Type = "Multiply",
            Value = value,
            SourceText = "$" .. script.Name,
            StackId = `TobiramaPassive1_{stat}`
        })
        buffs[stat] = newBuff
        maid:Add(newBuff)
    end

    local function updateBuffs()
        local cloneCount = getCloneCount()

        updateBuff("Damage", cloneCount * damageIncrease)
        updateBuff("Range", cloneCount * rangeIncrease)
    end

    local function getRandomOffset(): CFrame?
        local offsets = {}
        for _ = 1, 16 do
            local angle = random:NextNumber(0, math.pi * 2)
            local distance = random:NextNumber(5, 7.5)
            table.insert(offsets, CFrame.new(math.cos(angle) * distance, 0, math.sin(angle) * distance))
        end

        return PassiveUtils:FindClearCloneOffset(unit, unit:GetUnitName(), offsets, true)
    end

    local function removeClone(clone)
        local index = table.find(activeClones, clone)
        if not index then
            return
        end

        table.remove(activeClones, index)
        updateBuffs()
    end

    local function spawnClone(): boolean
        if getCloneCount() >= cloneCapacity then
            return false
        end

        local offset = getRandomOffset()
        if not offset then
            return false
        end

        local clone = PassiveUtils:SpawnClone(unit, {
            UnitName = unit:GetUnitName(),
            Offset = offset,
            Upgrade = unit:GetUpgrade(),
            Unsellable = true,
            Unupgradeable = true,
            SelectedOnPlacement = false,
            DisablePlacementSound = true,
            AccessoryDisabled = true,
            CanRelocate = false,
            CanNeverRelocate = true,
            SkinDisabled = true,
            PassivesDisabled = true,
            AbilitiesDisabled = true
        })
        if not clone then
            return false
        end

        clone.TobiramaShadowCloneOwner = unit;
        (unit:GetSignal("TobiramaShadowCloneAdded") :: UnitClass.Signal<UnitClass.Class>):Fire(clone)

        local function updateCloneDamage()
            if not clone or not next(clone) then
                return
            end

            clone:SetOverridedStats({
                Damage = unit:GetStat("Damage") * cloneDamage
            })
        end

        clone.Maid:Add(unit.StatsChanged:Connect(updateCloneDamage))
        table.insert(activeClones, clone)
        updateBuffs()
        updateCloneDamage()

        local attackCount = 0

        clone.Maid:Add(clone.AttackEnded:Connect(function(_attackName, attackType)
            if attackType ~= "Default" then
                return
            end

            attackCount += 1
            if attackCount < cloneAttackLimit then
                return
            end
            if clone.TobiramaShadowCloneExpired then
                return
            end

            clone.TobiramaShadowCloneExpired = true
            clone:StopAttackLoop()

            task.defer(function()
                if not clone or not next(clone) then
                    return
                end
                if clone.TobiramaShadowCloneFollowUp then
                    return
                end

                clone:Destroy()
            end)
        end :: UnitClass.AttackListener))

        clone.Maid:Add(unit.Upgraded:Connect(function()
            if not clone or not next(clone) then
                return
            end

            clone:SetUpgrade(unit:GetUpgrade())
            updateCloneDamage()
        end))

        clone.Maid:Add(function()
            removeClone(clone)
        end)
        maid:Add(clone)

        return true
    end

    local timer = unit:GetTimer(script.Name, {
        Interval = cloneInterval,
        FillGradient = "Rare",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(timer.Ticked:Connect(function()
        local spawned = spawnClone()
        if not spawned then
            timer:AddProgress(cloneInterval - 1)
        end
    end))

    maid:Add(function()
        table.clear(activeClones)
        table.clear(buffs)
    end)
end
