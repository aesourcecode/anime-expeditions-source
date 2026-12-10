local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    AmountPrompt = require(Package.Components.Prompts.Amount),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    OnConfirm: (amount: number) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local buildingStates = props.BuildingStates

    -- States
    local amount = scope:Value(1)
    local currentFuel = scope:KeyOf(buildingStates.Data, "Fuel")
    local secondsPerFuel = scope:KeyOf(buildingStates.UpgradeInfo, "SecondsPerFuel")
    local maxFuel = scope:KeyOf(buildingStates.Info, "MaxFuel")

    local fuelStates = scope:ItemProcessor({
        Asset = scope:KeyOf(buildingStates.Info, "FuelItem")
    })
    local maxAmount = scope:Computed(function(use, scope: typeof(scope))
        local currentFuel = use(currentFuel) or 0
        local maxFuel = use(maxFuel) or 1
        local ownedFuel = use(fuelStates.OwnedAmount) or 0
        return math.clamp(maxFuel - currentFuel, 1, math.min(maxFuel, ownedFuel))
    end)

    scope:AmountPrompt({
        Value = amount,
        Min = 1,
        Max = maxAmount,

        Title = "Add Fuel",
        Icon = Images.Icons_26px.Fire,
        Text = scope:Computed(function(use, scope: typeof(scope))
            local displayName = use(fuelStates.Name)
            return `How much {string.lower(displayName)} would you like to add?`
        end),
        SubText = scope:Computed(function(use, scope: typeof(scope))
            local amount = use(amount)
            local secondsPerFuel = use(secondsPerFuel) or 1
            return `(Fuel Time: {Utils.formatTime(amount * secondsPerFuel, 2, "Short")})`
        end),
        PlaceholderText = scope:Computed(function(use, scope: typeof(scope))
            local maxAmount = use(maxAmount)
            return `({1} - {maxAmount})`
        end),

        OnAccept = function()
            props.OnConfirm(peek(amount))
        end,
        OnCancel = function() end
    })
    return scope
end
