local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds:
- Spawn a $FireBroom next to this unit (Capacity: {2})

$FireBrooms:
- Deal {3}% of this unit's current damage
- Have a fixed SPA of {4}
- Have {5}% of this unit's current range
- Apply their own instance of $FireDoT

Once {2} $FireBrooms have been spawned by this unit:
- Spawn $FireBrooms from the base as summons

$FireBroomSummons:
- Deal {6}% of this unit's current damage when passing through an enemy
- Not receive damage when passing through an enemy
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local spawnInterval = parameters[1] or 5
    local broomCapacity = parameters[2] or 1
    local broomDamageMulti = parameters[3] and parameters[3] / 100 or 1
    local broomSPA = parameters[4] or 1
    local broomRangeMulti = parameters[5] and parameters[5] / 100 or 1
    local summonDamageMulti = parameters[6] and parameters[6] / 100 or 1
    local summonModelName = "BenimaruBroomSummon"
    local summonSpawnDelay = 0.25
    local summonSpeed = 30
    local activeBrooms = {}

    local broomCounter = unit:GetCounter("FireBrooms", {
        DisplayName = "Fire Banners",
        MaxValue = broomCapacity,
        FillGradient = "Red",
        Passive = parameters.Passive
    })
    maid:Add(broomCounter)

    local spawnTimer = unit:GetTimer(script.Name, {
        Interval = spawnInterval,
        FillGradient = "Red",
        Passive = parameters.Passive
    })
    maid:Add(spawnTimer)

    local function getBroomOffset(index: number): CFrame
        local angle = ((index - 1) / broomCapacity) * math.pi * 2
        local radius = 3

        return CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
    end

    local function getBroomCFrame(broom): CFrame
        return unit:GetCFrame() * broom.Offset
    end

    local function updateBroomCFrame(broom)
        local clone = broom.Clone
        if not clone or not next(clone) then
            return
        end

        clone:SetCFrame(getBroomCFrame(broom), true)
    end

    local function setBroomCount(value: number)
        if broomCounter and next(broomCounter) then
            broomCounter:Set(value)
        end
    end

    local function reindexBrooms()
        for index, broom in activeBrooms do
            broom.Index = index
            updateBroomCFrame(broom)
        end
    end

    local function spawnStaticClone(broom): boolean
        local offsets = { getBroomOffset(broom.Index) }
        for step = 1, 15 do
            local angle = ((broom.Index - 1) / broomCapacity) * math.pi * 2 + step * math.pi * 2 / 16
            table.insert(offsets, CFrame.new(math.cos(angle) * 3, 0, math.sin(angle) * 3))
        end
        local offset = PassiveUtils:FindClearCloneOffset(unit, "BenimaruBroom", offsets, true)
        if not offset then
            return false
        end
        broom.Offset = offset

        local clone = PassiveUtils:SpawnClone(unit, {
            UnitName = "BenimaruBroom",
            Offset = offset,
            BaseStatDerivations = {
                Range = broomRangeMulti
            },
            Unsellable = true,
            Unupgradeable = true,
            SelectedOnPlacement = false,
            DisablePlacementSound = true,
            SkinDisabled = true,
            AccessoryDisabled = true,
            CanRoam = true,
            CanRelocate = false,
            CanNeverRelocate = true,
            PassivesDisabled = true,
            AbilitiesDisabled = true
        })

        if not clone then
            return false
        end

        clone:HideTraitAura()

        -- Its Damage and SPA are pinned by the overrides below, so debuffs on them would
        -- do nothing but still show; they're refused instead
        clone.Maid:Add(clone:BeforeBuffReceived(function(data)
            if data.Canceled or not data.IsDebuff then
                return
            end
            if clone.OverridedStats[data.Buff:GetStat()] == nil then
                return
            end

            data.Canceled = true
        end))

        local function updateCloneDamage()
            if not clone or not next(clone) then
                return
            end

            clone:SetOverridedStats({
                Damage = unit:GetStat("Damage") * broomDamageMulti,
                SPA = broomSPA
            })
        end

        updateCloneDamage()

        clone.Maid:Add(clone:BeforeAttackStarted(function(attackParams)
            if attackParams.StatusEffects then
                attackParams.StatusEffects.Fire = {}
            else
                attackParams.StatusEffects = {
                    Fire = {}
                }
            end
        end))

        broom.Clone = clone
        broom.Maid:Add(clone)
        broom.Maid:Add(unit.StatsChanged:Connect(updateCloneDamage))

        broom.Maid:Add(unit.Upgraded:Connect(function()
            if not clone or not next(clone) then
                return
            end

            clone:SetUpgrade(unit:GetUpgrade())
            updateCloneDamage()
        end))
        return true
    end

    local function spawnTravelBroom(pathIndex: number?)
        local newSummon = PassiveUtils:SpawnSummon(unit, {
            Name = if unit:GetUnitName() == "BenimaruEVO" then "Fire Banner" else "Fire Broom",
            ModelName = summonModelName,

            Damage = 0,
            Health = math.huge,
            BypassPause = true,

            IgnoreHitDamage = true,
            PathIndex = pathIndex or 1,
            Speed = summonSpeed
        })
        if not newSummon then
            return
        end

        maid:Add(newSummon)
        maid:Add(newSummon.Touched:Connect(function(enemy)
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            unit:DamageEnemy(enemy, {
                Damage = unit:GetDamage() * summonDamageMulti,
                AttackType = "Extra",
                SkillName = "FireBroomSummon"
            })
            unit:ApplyStatusEffect(enemy, "Fire", {
                CooldownId = tostring(newSummon.Replica.Id),
                IgnoreApplyCount = true
            })
        end))
    end

    local function releaseBrooms()
        local broomsToRelease = table.clone(activeBrooms)
        if #broomsToRelease <= 0 then
            return
        end

        local pathIndex = PassiveUtils:FindRelevantPathIndex(unit, nil, unit:GetStat("Range") * 2) or 1
        for index, broom in broomsToRelease do
            maid:Add(unit.TimeManager:Delay((index - 1) * summonSpawnDelay, function()
                spawnTravelBroom(pathIndex)
            end))
            broom.Maid:Destroy()
        end

        setBroomCount(#activeBrooms)
    end

    local function createBroom()
        local broomMaid = Maid.new()
        local broom = {
            Index = #activeBrooms + 1,
            Maid = broomMaid
        }

        if not spawnStaticClone(broom) then
            broomMaid:Destroy()
            return
        end

        table.insert(activeBrooms, broom)
        maid:Add(broomMaid)

        broomMaid:Add(unit.CFrameChanged:Connect(function()
            updateBroomCFrame(broom)
        end))

        broomMaid:Add(function()
            local index = table.find(activeBrooms, broom)
            if index then
                table.remove(activeBrooms, index)
                if not unit.IsDestroying then
                    reindexBrooms()
                end
            end

            setBroomCount(#activeBrooms)
        end)

        setBroomCount(#activeBrooms)
    end

    maid:Add(spawnTimer.Ticked:Connect(function()
        if #activeBrooms >= broomCapacity then
            releaseBrooms()
            return
        end

        createBroom()
    end))

    maid:Add(function()
        for _, broom in table.clone(activeBrooms) do
            broom.Maid:Destroy()
        end

        table.clear(activeBrooms)
    end)
end
