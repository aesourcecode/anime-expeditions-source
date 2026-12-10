local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Set: Fusion.UsedAs<string>,
    UpgradeCount: Fusion.UsedAs<number>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local setInfo = scope:KeyOf(Dependencies.Information.GameUpgradesInfo.CardSets, props.Set)
    local cards = scope:KeyOf(Dependencies.GameState, "Cards")

    local setCounts = scope:Computed(function(use, scope: typeof(scope))
        local cards = use(cards) or {}
        local keys = Utils.Table.Keys(cards)
        return Dependencies.Information.GameUpgradesInfo:GetSetsAmount(keys)
    end)

    -- local setCounts = scope:Computed(function(use, scope: typeof(scope)) local cards =
    -- use(cards) or {} local keys = {}

    --  for cardKey, cardData in cards do local stack = use(cardData).Stack or 1

    --      for i = 1, stack do
    --          table.insert(keys, cardKey)
    --      end
    --  end

    --  local result = Dependencies.Information.GameUpgradesInfo:GetSetsAmount(keys)
    --  return result end)

    local upgradeCount = scope:Fallback(props.UpgradeCount, scope:KeyOf(setCounts, props.Set), 0)
    local setData = scope:Computed(function(use, scope: typeof(scope))
        local set = use(props.Set)
        if set then
            local count = use(upgradeCount) or 0
            return Dependencies.Information.GameUpgradesInfo:GetSetData(set, count)
        end
    end)

    local nextThreshold = scope:KeyOf(setData, "NextThreshold")
    local nextBonusKey = scope:KeyOf(setData, "NextBonusKey")
    local currentThreshold = scope:KeyOf(setData, "CurrentThreshold")
    local currentBonusKey = scope:KeyOf(setData, "CurrentBonusKey")

    local currentBonusInfo = scope:KeyOf(Dependencies.Information.GameUpgradesInfo.CardSetBonuses, currentBonusKey)
    local currentRarity = scope:KeyOf(currentBonusInfo, "Rarity")
    local gradient = scope:Switch(currentRarity)({
        Default = Colors.Gradients.Grey,
        Rare = Colors.Gradients.Third,
        Epic = Colors.Gradients.Second,
        Legendary = Colors.Gradients.First
    })

    local nextBonusInfo = scope:KeyOf(Dependencies.Information.GameUpgradesInfo.CardSetBonuses, nextBonusKey)
    local nextRarity = scope:KeyOf(nextBonusInfo, "Rarity")
    local nextGradient = scope:Switch(nextRarity)({
        Default = Colors.Gradients.White,
        Rare = Colors.Gradients.Third,
        Epic = Colors.Gradients.Second,
        Legendary = Colors.Gradients.First
    })
    local hasBonusNextUpgrade = scope:Computed(function(use, scope: typeof(scope))
        local upgradeCount = use(upgradeCount) or 0
        local nextThreshold = use(nextThreshold) or upgradeCount
        return upgradeCount + 1 == nextThreshold
    end)

    local setBonuses = scope:Computed(function(use, scope: typeof(scope))
        local set = use(props.Set)
        return Dependencies.Information.GameUpgradesInfo:GetSetBonuses(set)
    end)

    return {
        Set = props.Set,
        DisplayName = scope:KeyOf(setInfo, "Name"),
        Icon = scope:KeyOf(setInfo, "Icon"),
        Gradient = gradient,
        Upgrades = Dependencies.Information.GameUpgradesInfo.Cards,
        Bonuses = Dependencies.Information.GameUpgradesInfo.CardSetBonuses,

        UpgradeCount = upgradeCount,
        SetBonuses = setBonuses,
        CurrentThreshold = currentThreshold,
        CurrentBonusKey = currentBonusKey,
        IsActive = scope:IsValid(currentBonusKey),

        NextThreshold = nextThreshold,
        NextBonusKey = nextBonusKey,
        NextGradient = nextGradient,
        HasBonusNextUpgrade = hasBonusNextUpgrade
    }
end

export type State = typeof(processor())
return processor
