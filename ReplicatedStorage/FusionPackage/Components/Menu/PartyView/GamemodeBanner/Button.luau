local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

type Properties = GamemodeBanner.Properties & {
    Text: Fusion.UsedAs<string>?,
    DisplayType: "Default" | "Compact"
}
local DefaultProperties: Properties = {
    FillDirection = Enum.FillDirection.Vertical,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    PaddingBottom = UDim.new(0, 16),

    Text = "Play",
    DisplayType = "Default"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local mapStates = props.MapStates or scope:QueueDataProcessor(props.QueueData)

    return scope:GamemodeBanner(Utils.merge(props, {
        MapStates = mapStates,

        Content = {
            props.Content,

            scope:PrimaryButton({
                Size = scope:Switch(props.DisplayType)({
                    Default = UDim2.fromOffset(240, 64),
                    Compact = UDim2.fromOffset(64, 64)
                }),
                Text = scope:Computed(function(use)
                    if use(props.DisplayType) ~= "Default" then
                        return
                    end

                    if use(mapStates.Unlocked) then
                        return use(props.Text)
                    end
                    return "Locked"
                end),
                TextSize = 24,
                Icon = scope:Computed(function(use)
                    if use(props.DisplayType) ~= "Compact" then
                        return
                    end

                    if use(mapStates.Unlocked) then
                        return Images.Icons_26px.RightArrow
                    end
                    return Images.Icons_26px.Locked
                end),
                Gradient = Colors.Gradients.Green,
                Disabled = scope:Not(mapStates.Unlocked),
                LayoutOrder = 100,

                [OnEvent("Activated")] = props[OnEvent("Activated")]
            })
        }
    }))
end
