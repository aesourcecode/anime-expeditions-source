local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")
local Information = require(ReplicatedStorage.Shared.Information)

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ExpeditionBuilding = require(Package.Components.Expeditions.ExpeditionBuilding)
}

local Dependencies = require(Package.Dependencies)

local function rollEquipmentStats(equipmentName: string)
    local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
    assert(equipmentInfo, `Gear info not found for {equipmentName}`)

    local rolledStats = {}

    for statIndex, statInfo in equipmentInfo.Stats do
        local possibleStats = statInfo.Types
        local randomIndex = math.random(1, #possibleStats)

        local randomRange = Information.Equipment:GetRandomRange(1)
        local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

        rolledStats[statIndex] = {
            Type = randomIndex,
            Value = randomValue
        }
    end
    return rolledStats
end

local function rollEquipmentPassives(equipmentName: string)
    local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
    local passives = equipmentInfo.Passives or {}
    if #passives > 0 then
        local output = {}

        for index, possiblePassives in passives do
            local passiveIndex = math.random(#possiblePassives)
            local passiveName = possiblePassives[passiveIndex]
            local passiveInfo = Information.Passives:GetInfo(passiveName)
            assert(passiveInfo, `Equipment {equipmentName} has an invalid passive {passiveName}`)

            local parameterRolls = {}
            for parameterIndex in passiveInfo.Parameters do
                local randomRange = Information.Equipment:GetRandomRange(1)
                local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

                parameterRolls[parameterIndex] = randomValue
            end
            output[index] = {
                Type = passiveIndex,
                Values = parameterRolls
            }
        end

        return output
    end
end

local function rollEquipmentAbilities(equipmentName: string)
    local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
    local abilities = equipmentInfo.Abilities or {}

    if #abilities > 0 then
        local output = {}

        for index, possibleAbilities in abilities do
            local abilityIndex = math.random(#possibleAbilities)
            local abilityName = possibleAbilities[abilityIndex]
            local abilityInfo = Information.Abilities:GetInfo(abilityName)
            assert(abilityInfo, `Equipment {equipmentName} has an invalid ability {abilityName}`)

            local parameterRolls = {}
            for parameterIndex in abilityInfo.Parameters do
                local randomRange = Information.Equipment:GetRandomRange(1)
                local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

                parameterRolls[parameterIndex] = randomValue
            end

            output[index] = {
                Type = abilityIndex,
                Values = parameterRolls
            }
        end

        return output
    end
end

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.Settings = {
        EquipmentStatFiltering = {
            Mythic = true,
            Rare = true
        }
    }
    playerData.ExpeditionData = {
        Projects = {
            Project1 = {
                Active = true
            }
        },
        Buildings = {
            GoldMine = {
                Upgrade = 1
            },
            ResearchLab = {
                Upgrade = 2
            },
            TrainingGrounds = {
                Upgrade = 2,

                Units = {
                    ["1"] = os.time() - (5 * 15 * 60)
                }
            },
            Armory = {
                Upgrade = 2
            }
        },
        Upgrades = {
            IncreasedRewards1 = true,
            IncreasedRewards2 = true,
            IncreasedRewards3 = true,
            IncreasedRewards4 = true,
            IncreasedRewards5 = true,
            IncreasedRewards6 = true,
            IncreasedRewards7 = true,
            IncreasedRewards8 = true,
            IncreasedRewards9 = true
        }
    }

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:ExpeditionBuilding({
                Building = "Armory",
                Page = "ScrapEquipment"
            })
        }
    }

    scope:TooltipController({})

    scope:BindAction("ExpeditionBuilding_RerollEquipment", function(equipmentId, lockedValues, isFiltered)
        local equipmentData = playerData.EquipmentData[equipmentId]

        local locked = {
            Stats = lockedValues.Stats or {},
            Passives = lockedValues.Passives or {},
            Abilities = lockedValues.Abilities or {}
        }

        local equipmentName = equipmentData.Asset
        local rolled = {
            Stats = rollEquipmentStats(equipmentName),
            Passives = rollEquipmentPassives(equipmentName),
            Abilities = rollEquipmentAbilities(equipmentName)
        }

        -- Keep locked values
        for key, rolledValues in rolled do
            local lockedValues = locked[key]

            for index, rolledValue in rolledValues do
                local isLocked = lockedValues[tostring(index)]
                if isLocked then
                    local oldValues = equipmentData[key] or {}
                    rolledValues[index] = oldValues[index]
                end
            end
        end

        equipmentData.Stats = rolled.Stats
        equipmentData.Passives = rolled.Passives
        equipmentData.Abilities = rolled.Abilities
        equipmentData.RerollAmount = (equipmentData.RerollAmount or 0) + 1
        Dependencies.PlayerData:set(playerData)

        return rolled
    end)
    scope:BindAction("ToggleEquipmentStatFilter", function(rarity: string)
        local statFilters = playerData.Settings.EquipmentStatFiltering
        if statFilters[rarity] then
            statFilters[rarity] = false
        else
            statFilters[rarity] = true
        end
        Dependencies.PlayerData:set(playerData)
        return statFilters
    end)

    return function()
        scope:doCleanup()
    end
end
