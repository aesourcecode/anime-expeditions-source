local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Rules = require(ReplicatedStorage.Shared.ActUnlocks)
local State = require(Package.State)

export type State = {
    CanUse: Fusion.Computed<boolean>,
    Confirmation: Fusion.Computed<string>,
    Description: Fusion.Computed<string?>,
    HasUnlock: Fusion.Computed<boolean>,
    Item: Fusion.Computed<string?>,
    ItemName: Fusion.Computed<string>,
    Label: Fusion.Computed<string>,
    OwnedAmount: Fusion.Computed<number>,
    Requirement: Fusion.Computed<string>,
    RequirementTooltip: Fusion.Computed<string?>,
    ResultRequirement: Fusion.Computed<string?>,
    Source: Fusion.Computed<string?>,
    Unlocked: Fusion.Computed<boolean>
}

return function(scope: Fusion.Scope, props): State
    local scope = Fusion.innerScope(scope, Fusion, State)
    local playerData = props.PlayerData or Dependencies.PlayerData
    local information = props.Information or Dependencies.Information
    local item = scope:Computed(function(use)
        local asset = use(props.Item)
        if asset then
            return if Rules.Items[asset] then asset else nil
        end
        return Rules.Find(use(props.Gamemode), use(props.MapName), use(props.ActName))
    end)
    local definition = scope:KeyOf(Rules.Items, item)
    local unlockedActs = scope:KeyOf(playerData, "UnlockedActs")
    local unlocked = scope:Computed(function(use)
        return Rules.IsUnlocked(use(unlockedActs), use(definition))
    end)
    local ownedAmount = scope:TKeyOf(playerData, { "ItemData", item, "Amount" }, 0)
    local itemName = scope:Computed(function(use)
        local asset = use(item)
        local info = asset and use(information):GetAsset(asset)
        return info and info.DisplayName or asset or ""
    end)
    local label = scope:Computed(function(use)
        local data = use(definition)
        return if data then Rules.GetLabel(use(information), data) else ""
    end)
    local description = scope:Computed(function(use)
        if not use(definition) then
            return nil
        end
        return `Permanently unlocks {use(label)}.`
    end)
    local source = scope:Computed(function(use)
        local data = use(definition)
        return if data and data.Source
            then `Drops from enemies in {Rules.GetLabel(use(information), data.Source)}.`
            else nil
    end)
    return {
        Item = item,
        HasUnlock = scope:IsValid(definition),
        Unlocked = unlocked,
        OwnedAmount = ownedAmount,
        ItemName = itemName,
        Label = label,
        Description = description,
        Source = source,
        Requirement = scope:Computed(function(use)
            return `Requires 1x {use(itemName)}`
        end),
        ResultRequirement = scope:Computed(function(use)
            local data = use(definition)
            return if data then `{data.ActName} requires 1x {use(itemName)}.` else nil
        end),
        RequirementTooltip = scope:Computed(function(use)
            if use(ownedAmount) > 0 then
                return "Use from Items to permanently unlock this act."
            end
            return use(source)
        end),
        CanUse = scope:And(scope:IsValid(definition), scope:Not(unlocked), scope:IsGreaterThan(ownedAmount, 0)),
        Confirmation = scope:Computed(function(use)
            return `Use 1x {use(itemName)} to permanently unlock {use(label)}? This consumes the item.`
        end)
    }
end
