local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local CidKit = require(script.Parent.CidKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Rising Nuclear: After attacking the same enemy {1} times, inflict that enemy with
$Radiation
- $Radiation: Deals {2}% of this unit's Damage in {3} ticks over {4} seconds
- Non-Boss enemies afflicted with $Radiation will be executed at or below {5}% Health

On attack against an enemy afflicted with $Radiation:
- Increase the damage factor of existing $Radiation on that enemy by +{6}% (Up to +{7}%)
  If this placement matches the source of the $Radiation:
- Refresh the duration of $Radiation on that enemy
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local attacksToInflict = parameters[1] or 3
    local radiationDamage = parameters[2] and parameters[2] / 100 or 0.1
    local radiationTicks = parameters[3] or 7
    local radiationDuration = parameters[4] or 14
    local executeThreshold = parameters[5] and parameters[5] / 100 or 0.1
    local factorPerAttack = parameters[6] and parameters[6] / 100 or 0.15
    local factorCap = parameters[7] and parameters[7] / 100 or 0.75

    -- Basic attacks on each enemy since its last Radiation
    local hitCounts = setmetatable({}, { __mode = "k" })

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        local enemy = damageInfo.Enemy

        local radiation: any = CidKit.FindRadiation(enemy)
        if radiation then
            radiation:Boost(factorPerAttack)
            if radiation.Source == unit.ID then
                radiation:Refresh()
            end
            return
        end

        local count = (hitCounts[enemy] or 0) + 1
        if count < attacksToInflict then
            hitCounts[enemy] = count
            return
        end

        hitCounts[enemy] = nil
        unit:ApplyStatusEffect(enemy, CidKit.Radiation, {
            Scaling = radiationDamage,
            Ticks = radiationTicks,
            Duration = radiationDuration,
            ExecuteThreshold = executeThreshold,
            FactorCap = factorCap
        })
    end))

    maid:Add(function()
        table.clear(hitCounts)
    end)

    -- // Stack counter: every Radiation stack on the map (base effect included), which
    -- $CidAbility1 consumes. Full once the stacks reach the ability's growth cap. Shown
    -- capped there (63 stacks show as 50/50), since stacks past it add no damage
    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local abilityParameters = unit:GetAbilityParameters(CidKit.TotalAreaNuclear) or {}
    local abilityDamagePerStack = abilityParameters[2] or 10
    local abilityGrowthCap = abilityParameters[3] or 500
    local stacksToCap = math.max(math.ceil(abilityGrowthCap / abilityDamagePerStack - 1e-9), 1)

    local stackCounter = unit:GetCounter(script.Name, {
        MaxValue = stacksToCap,
        FillGradient = "BrightPurple",
        Passive = parameters.Passive,
        TooltipDescription = "Radiation stacks on all enemies. Atom's ability reaches its damage cap when this is full"
    })
    maid:Add(stackCounter)

    maid:Add(CidKit.WatchRadiationStacks(gameClass, function(stacks)
        local shownStacks = math.min(stacks, stacksToCap)
        if shownStacks ~= stackCounter:GetValue() then
            stackCounter:Set(shownStacks)
        end
    end))
end
