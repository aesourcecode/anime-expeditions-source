local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    GameUnitEncounterBuff = require(Package.Components.Processors.GameUnit.GameUnitEncounterBuff),
    GameUnitTimeProcessor = require(Package.Components.Processors.GameUnit.GameUnitTime)
}

-- `unitTime`: the time on the clock of the unit holding the buff (GameUnitTime), which
-- it's stamped on
local function processor(scope: Fusion.Scope, buffData: Fusion.UsedAs<{}>, unitTime: Fusion.UsedAs<number?>?)
    local scope = innerScope(scope, Fusion, State)

    local buffValue = scope:KeyOf(buffData, "Value")
    local buffType = scope:KeyOf(buffData, "Type")
    local buffDuration = scope:KeyOf(buffData, "Duration")
    local buffStartTime = scope:KeyOf(buffData, "StartTime")
    local buffSource = scope:KeyOf(buffData, "Source")

    local rawBuffStat = scope:KeyOf(buffData, "Stat")
    local isTraitBuff = scope:IsValid(scope:KeyOf(Dependencies.Information.Traits.TraitData, rawBuffStat))
    local buffStat = scope:Switch(isTraitBuff)({
        [true] = "Damage",
        [false] = rawBuffStat
    })

    local statName = scope:Fallback(
        scope:KeyOf(buffData, "StatDisplayName"),
        scope:Switch(buffStat)(Constants.StatDisplayNames, buffStat)
    )
    local statIcon = scope:Switch(buffStat)(Constants.StatIcons, Constants.StatIcons.Level)
    local statColor = scope:Switch(buffStat)(Constants.StatColors, Colors.White)

    local isReverse = scope:Switch(buffStat)({
        Default = false,
        SPA = true,
        Cost = true
    })
    local isBuff = scope:Computed(function(use, scope: typeof(scope))
        local buffValue = use(buffValue)
        if not buffValue then
            return
        end

        local buffType = use(buffType) or "Add"
        if buffValue == 0 then
            return
        end

        local isReverse = use(isReverse)
        return if isReverse then buffValue < 0 else buffValue > 0
    end)
    local buffGradient = scope:Switch(isBuff)({
        Default = Colors.Gradients.SolidWhite,
        [true] = Colors.Gradients.Green,
        [false] = Colors.Gradients.Red
    })

    local sessionTime = scope:KeyOf(Dependencies.GameState, "SessionTime")
    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local sessionTime = use(unitTime) or use(sessionTime) or 0
        local startTime = use(buffStartTime) or 0
        local duration = use(buffDuration)

        if duration and startTime and sessionTime then
            return math.clamp(duration - (sessionTime - startTime), 0, duration)
        end
    end)

    local isPercentage = scope:KeyOf(Dependencies.Information.PercentageStats, buffStat)
    local statSuffix = scope:Switch(isPercentage)({
        [true] = "%",
        Default = scope:Switch(buffStat)(Constants.StatSuffixes)
    })
    local formattedValue = scope:Computed(function(use, scope: typeof(scope))
        local buffType = use(buffType) or "Add"
        local buffValue = use(buffValue) or 0

        if buffType == "Add" then
            local statSuffix = use(statSuffix) or ""
            local sign = if buffValue > 0 then "+" else ""
            return `{sign}{Utils.convertNumber(buffValue, 2)}{statSuffix}`
        end
        return `{Utils.roundNumber(1 + buffValue, 2)}x`
    end)

    return table.freeze({
        Stat = buffStat,
        Value = buffValue,
        FormattedValue = formattedValue,
        Type = buffType,
        Duration = buffDuration,
        StartTime = buffStartTime,
        Source = buffSource,

        DisplayName = scope:Switch(isBuff)({
            [true] = scope:Output(string.format, "%s Buff", statName),
            [false] = scope:Output(string.format, "%s Debuff", statName)
        }),

        StatDisplayName = statName,
        StatGradient = scope:Output(
            ColorSequence.new,
            scope:Output(Utils.overlay, statColor, Colors.White, 0.5),
            scope:Output(Utils.overlay, statColor, Colors.Black, 0.5)
        ),
        StatColor = statColor,
        StatIcon = statIcon,
        HasStatIcon = scope:IsValid(statIcon),

        IsBuff = isBuff,
        BuffGradient = buffGradient,
        BuffColor = scope:KeyOf(buffGradient, "Keypoints", 1, "Value"),

        TimeLeft = timeLeft,
        HasTimeLeft = scope:IsGreaterThan(timeLeft, 0)
    })
end

export type State = typeof(processor())

return function(scope: Fusion.Scope, gameUnitId: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State, Components)

    local buffs = scope:KeyOf(Dependencies.Buffs, gameUnitId)
    local unitData = scope:KeyOf(Dependencies.GameUnits, gameUnitId)
    local burnDamageBonus = scope:KeyOf(unitData, "JokerBurnDamageBonus")
    local encounterBuff = scope:GameUnitEncounterBuff(gameUnitId)
    local unitTime = scope:GameUnitTimeProcessor({ GameUnitID = gameUnitId })

    local deduplicatedBuffs = scope:Computed(function(use, scope: typeof(scope))
        local rawBuffs = use(buffs) or {}
        local winningBuffIds = {}
        local output = {}

        for buffId, buffState in rawBuffs do
            local buffData = use(buffState) or {}
            local stackId = buffData.StackId

            if not stackId then
                output[buffId] = buffData
                continue
            end

            local currentWinnerId = winningBuffIds[stackId]
            local currentWinnerData = currentWinnerId and output[currentWinnerId]

            if currentWinnerData and currentWinnerData.Value >= buffData.Value then
                continue
            end

            if currentWinnerId then
                output[currentWinnerId] = nil
            end

            winningBuffIds[stackId] = buffId
            output[buffId] = buffData
        end

        -- Burn already scales in the passive; this row never enters combat buff
        -- calculations.
        local burnBonus = use(burnDamageBonus)
        if type(burnBonus) == "number" and burnBonus > 0 then
            output.JokerBurnDamageBonus = {
                Stat = "DoTDamage",
                StatDisplayName = "Burn DMG Dealt",
                Type = "Add",
                Value = burnBonus * 100,
                Source = "$JokerPassive3"
            }
        end

        local encounterData = use(encounterBuff)
        if encounterData then
            output.ExpeditionArchetypeAdjustment = encounterData
        end

        return output
    end)

    local stableKeys = scope:StableKeys(deduplicatedBuffs)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), buffId: string)
        local buffData = scope:KeyOf(deduplicatedBuffs, buffId)
        return buffId, processor(scope, buffData, unitTime)
    end)
end
