--[[

FiltersPresentation

Builds the filter button using a per-instance prompt constructor without importing the
public filter prompt composition.

--]]

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

const FilterSelectionTypes = require("@game/ReplicatedStorage/FusionPackage/Components/Prompts/FilterSelectionTypes")
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

export type Properties = PrimaryButton.Properties & {
    Filters: Fusion.Value<{ any }?>,
    ForcedFilters: Fusion.UsedAs<{}>?,
    FilterType: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HideText: Fusion.UsedAs<boolean>?,
    StackOrder: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(160, 44),
    Text = "Filters",
    Icon = Images.Icons_26px.Filter,
    TextSize = 22,
    HideText = false
}

return function(scope: Fusion.Scope, props: Properties, filterPrompt: FilterSelectionTypes.Constructor)
    local scope = innerScope(scope, Fusion, State, Components, { FilterSelectionPrompt = filterPrompt })
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local filters = props.Filters or scope:Value({})
    local isDisabled = scope:IsInvalid(scope:ChildOf(Package.Components.Prompts.FilterSelection, props.FilterType))

    scope:Observer(props.FilterType):onChange(function()
        filters:set({})
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function promptFilters()
        scope:FilterSelectionPrompt(Utils.merge(props, {
            Filters = filters,
            ForcedFilters = props.ForcedFilters,
            Gradient = gradient,

            OnConfirm = function(...)
                filters:set(...)
            end
        }))
    end

    return scope:PrimaryButton(Utils.merge(props, {
        Text = scope:Switch(props.HideText)({
            [false] = props.Text
        }),
        Gradient = scope:Switch(scope:IsFilled(filters))({
            [false] = Colors.Gradients.Grey,
            [true] = gradient
        }),
        Disabled = scope:Or(props.Disabled, isDisabled),

        [OnEvent("Activated")] = promptFilters
    }))
end
