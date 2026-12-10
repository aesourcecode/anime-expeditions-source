local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    After this unit scores {1} takedowns in Imperfect form:
    - Spawn $Mecha17 as an enemy $Boss

    When $Mecha17 is defeated:
    - This unit transforms from Imperfect to Semiperfect form

    After this unit scores {2} takedowns in Imperfect form:
    - Spawn $Mecha18 as an enemy $Boss

    When $Mecha18 is defeated:
    - This unit transforms from Semiperfect to Perfect form
]]

local function getTransformationName(unit: UnitClass.Class, transformation: string)
    local transformationName = transformation
    local skinName = unit:GetSkinName()

    if skinName == "CellBallinSkin" and transformation == "SemiPerfectCell" then
        transformationName = "SemiPerfectCellBallin"
    end
    if skinName == "CellBallinSkin" and transformation == "PerfectCell" then
        transformationName = "PerfectCellBallin"
    end
    if skinName == "CellGundamSkin" then
        transformationName = "CellGundamSkin"
    end

    return transformationName
end

local function findTransformationPath(unit: UnitClass.Class)
    local paths = PassiveUtils:FindPathsInRange(unit, nil, 999_999)
    for pathIndex in paths do
        -- Infernal routes disappear with their owner and cannot host evolution bosses.
        if typeof(pathIndex) == "string" and string.sub(pathIndex, 1, 9) == "Infernal_" then
            paths[pathIndex] = nil
        end
    end
    return EnemyUtils:GetClosestPathIndex(paths, unit:GetCFrame().Position)
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local imporfectTakedowns = parameters[1] or 1
    local semiPerfectTakedowns = parameters[2] or 2
    local boss1Health = parameters[3] or 10_000
    local boss2Health = parameters[4] or 20_000

    local newMaid = Maid.new()
    maid:Add(newMaid)

    local hasEquipment = false
    local cellAbilityNames = {
        CellAbility1 = true,
        CellAbility2 = true
    }

    local equipmentData = unit:GetEquipmentData() or {}
    for index, data in equipmentData do
        if data.Asset == "CellEquipment" then
            hasEquipment = true
            cellAbilityNames = { CellEquipmentAbility1 = true, CellEquipmentAbility2 = true }
            break
        end
    end

    local function clearCellAbilityCooldown(abilityName: string)
        local cooldown = CooldownClass.Get(unit, abilityName)
        if cooldown and next(cooldown) then
            cooldown:Destroy()
        end
    end

    local function clearCellAbilityCooldowns()
        for abilityName in cellAbilityNames do
            clearCellAbilityCooldown(abilityName)
        end
    end

    local function addCellAbility(abilityName: string)
        if hasEquipment and abilityName == "CellAbility1" then
            abilityName = "CellEquipmentAbility1"
        end
        if hasEquipment and abilityName == "CellAbility2" then
            abilityName = "CellEquipmentAbility2"
        end

        clearCellAbilityCooldown(abilityName)
        unit:AddAbility(abilityName)

        newMaid:Add(function()
            unit:RemoveAbility(abilityName)
        end)
    end

    maid:Add(unit:BeforeAbilityCooldownApplied(function(params)
        if cellAbilityNames[params.Name] then
            params.Type = "Local"
        end
    end))

    local function startPassive()
        newMaid:Destroy()

        local newCounter = unit:GetCounter(script.Name, {
            DisplayName = "Takedowns",
            MaxValue = imporfectTakedowns,
            FillGradient = "Green",
            Passive = parameters.Passive
        })
        newMaid:Add(newCounter)

        local activeBoss: UnitClass.Enemy? = nil
        local counterLocked = false

        local function isCounterLocked()
            return counterLocked or (activeBoss and next(activeBoss) and activeBoss.Alive)
        end

        local function pauseCounter()
            if newCounter and next(newCounter) then
                newCounter:Pause()
            end
        end

        local function resumeCounter(maxValue: number)
            if newCounter and next(newCounter) then
                newCounter:Empty()
                newCounter:SetMax(maxValue)
                newCounter:Resume()
            end
        end

        local function trackBossInMaid(boss: UnitClass.Enemy, bossLabel: string)
            newMaid:Add(function()
                local stillAlive = boss and next(boss) and boss.Alive
                if boss and next(boss) and boss.Destroy then
                    boss:Destroy()
                end
            end)
        end

        newMaid:Add(unit.Takedown:Connect(function()
            if newCounter and next(newCounter) then
                newCounter:Add(1)
            end
        end))

        newMaid:Add(newCounter.Maxed:Connect(function()
            if unit:IsTransformed() then
                return
            end
            if isCounterLocked() then
                return
            end

            local gameClass = unit.GameClass
            if not gameClass then
                return
            end

            local closestPathIndex = findTransformationPath(unit)
            if not closestPathIndex then
                return
            end

            local newEnemy: UnitClass.Enemy = gameClass:SpawnEnemy({
                Name = "Mecha 17",
                ModelName = "Android 17",
                Type = "Boss",
                Health = boss1Health,
                PathIndex = closestPathIndex,
                DisabledBaseDamage = true,
                Sandbox = true,
                BypassPause = true,
                Tags = { "NonWave" }
            }, owner)
            if not newEnemy or not next(newEnemy) then
                return
            end

            trackBossInMaid(newEnemy, "Mecha 17")
            activeBoss = newEnemy
            counterLocked = true
            pauseCounter()

            newMaid:Add(newEnemy.Died:Once(function()
                local transformationName = getTransformationName(unit, "SemiPerfectCell")
                if unit:GetCurrentTransformation() then
                    return
                end

                local transformationData = {
                    TransformationName = transformationName,
                    SkillName = "Transformation1",
                    CancelAttack = true,
                    Maid = newMaid
                }

                unit:Transform(transformationData, function()
                    if activeBoss == newEnemy then
                        activeBoss = nil
                    end

                    counterLocked = false
                    resumeCounter(semiPerfectTakedowns)

                    unit.SemiPerfect = true
                    addCellAbility("CellAbility1")
                    newMaid:Add(unit:SetOverridedBaseStats({
                        SkillName = "Skill2",
                        HitboxType = "Circle",
                        HitboxSize = 9.5
                    }))
                end)
            end))
        end))

        newMaid:Add(newCounter.Maxed:Connect(function()
            if unit:GetCurrentTransformation() ~= getTransformationName(unit, "SemiPerfectCell") then
                return
            end
            if isCounterLocked() then
                return
            end

            local closestPathIndex = findTransformationPath(unit)
            if not closestPathIndex then
                return
            end

            local newEnemy: UnitClass.Enemy = gameClass:SpawnEnemy({
                Name = "Mecha 18",
                ModelName = "Android 18",
                Type = "Boss",
                Health = boss2Health,
                PathIndex = closestPathIndex,
                DisabledBaseDamage = true,
                Sandbox = true,
                BypassPause = true,
                Tags = { "NonWave" }
            }, owner)
            if not newEnemy or not next(newEnemy) then
                return
            end

            trackBossInMaid(newEnemy, "Mecha 18")
            activeBoss = newEnemy

            counterLocked = true
            pauseCounter()

            newMaid:Add(newEnemy.Died:Once(function()
                if activeBoss == newEnemy then
                    activeBoss = nil
                end
                counterLocked = false

                local transformationData = {
                    TransformationName = getTransformationName(unit, "PerfectCell"),
                    SkillName = "Transformation2",
                    CancelAttack = true,
                    Maid = newMaid
                }
                unit:Transform(transformationData, function()
                    if newCounter and next(newCounter) then
                        newCounter:Destroy()
                        newCounter = nil
                    end

                    unit.Perfect = true
                    addCellAbility("CellAbility2")
                    newMaid:Add(
                        unit:SetOverridedBaseStats({ SkillName = "Skill3", HitboxType = "Line", HitboxSize = 10 })
                    )
                end)
            end))

            newMaid:Add(newEnemy.Destroyed:Once(function() end))
        end))
    end

    startPassive()
    maid:Add(unit:GetSignal("AbilityTransformationReset"):Connect(function()
        newMaid:Destroy()
        clearCellAbilityCooldowns()
        startPassive()
    end))
end
