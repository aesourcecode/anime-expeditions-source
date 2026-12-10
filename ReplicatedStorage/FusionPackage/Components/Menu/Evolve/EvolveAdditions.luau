local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray)
}

type Properties = StyledVirtualScroller.Properties & {
    UnitStates: UnitProcessor.State,
    EvolvedStates: UnitProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local unitStates = props.UnitStates
    local evolvedStates = props.EvolvedStates

    local newAdditions = scope:Computed(function(use, scope: typeof(scope))
        local oldUpgradeInfo = use(unitStates.UpgradeInfo) or {}
        local newUpgradeInfo = use(evolvedStates.UpgradeInfo) or oldUpgradeInfo
        local newAbilities, newPassives, newStatusEffects, newAttacks = {}, {}, {}, {}
        local old = {}

        for upgrade, upgradeStats in oldUpgradeInfo do
            local skillName = upgradeStats.SkillName or "Skill1"
            local abilities = upgradeStats.Abilities or {}
            local passives = upgradeStats.Passives or {}
            local statusEffects = upgradeStats.StatusEffects or {}

            for _, features in { abilities, passives, { skillName } } do
                for _, feature in features do
                    old[feature] = true
                end
            end
            for statusEffect in statusEffects do
                old[statusEffect] = true
            end
        end

        for upgrade, upgradeStats in newUpgradeInfo do
            local skillName = upgradeStats.SkillName or "Skill1"
            local abilities = upgradeStats.Abilities or {}
            local passives = upgradeStats.Passives or {}
            local statusEffects = upgradeStats.StatusEffects or {}

            for _, ability in abilities do
                if old[ability] then
                    continue
                end

                newAbilities[ability] = true
            end
            for _, passive in passives do
                if old[passive] then
                    continue
                end

                newPassives[passive] = true
            end
            for statusEffect in statusEffects do
                if old[statusEffect] then
                    continue
                end

                newStatusEffects[statusEffect] = true
            end
            if not old[skillName] then
                newAttacks[skillName] = true
            end
        end

        return {
            Abilities = newAbilities,
            Passives = newPassives,
            StatusEffects = newStatusEffects,
            Attacks = newAttacks,
            UpgradeCount = math.max(#newUpgradeInfo - #oldUpgradeInfo, 0)
        }
    end)
    local newAttacks = scope:KeyOf(newAdditions, "Attacks")
    local newAbilities = scope:KeyOf(newAdditions, "Abilities")
    local newPassives = scope:KeyOf(newAdditions, "Passives")
    local newStatusEffects = scope:KeyOf(newAdditions, "StatusEffects")
    local newUpgradeCount = scope:KeyOf(newAdditions, "UpgradeCount")

    local attackCount = scope:Length(newAttacks)
    local abilityCount = scope:Length(newAbilities)
    local passiveCount = scope:Length(newPassives)
    local statusEffectCount = scope:Length(newStatusEffects)

    local additions = scope:Computed(function(use, scope: typeof(scope))
        local attackCount = use(attackCount)
        local abilityCount = use(abilityCount)
        local passiveCount = use(passiveCount)
        local statusEffectCount = use(statusEffectCount)
        local newUpgradeCount = use(newUpgradeCount)
        local output = {}

        if attackCount > 0 then
            local suffix = if attackCount == 1 then "" else "s"
            table.insert(output, `{attackCount} New Attack{suffix}`)
        end
        if abilityCount > 0 then
            local suffix = if abilityCount == 1 then "y" else "ies"
            table.insert(output, `{abilityCount} New Abilit{suffix}`)
        end
        if passiveCount > 0 then
            local suffix = if passiveCount == 1 then "" else "s"
            table.insert(output, `{passiveCount} New Passive{suffix}`)
        end
        if statusEffectCount > 0 then
            local suffix = if statusEffectCount == 1 then "" else "s"
            table.insert(output, `{statusEffectCount} New Status Effect{suffix}`)
        end
        if newUpgradeCount > 0 then
            local suffix = if newUpgradeCount == 1 then "" else "s"
            table.insert(output, `{newUpgradeCount} New Upgrade{suffix}`)
        end

        return output
    end)

    return scope:StyledVirtualScroller(Utils.merge(props, {
        BackgroundColor3 = Colors.Black,
        ItemHeight = 36,
        ItemPadding = 4,
        ItemCount = scope:Length(additions),

        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local additionText = scope:KeyOf(additions, index)

            return scope:DarkGrayBlock({
                Size = UDim2.new(1, 0, 0, 36),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Output(string.format, "+ %s", additionText),
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextWrapped = true
                    })
                }
            })
        end
    }))
end
