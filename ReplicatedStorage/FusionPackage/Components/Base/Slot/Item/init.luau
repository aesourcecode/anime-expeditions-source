local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    DarkTag = require(Package.Components.Labels.DarkTag),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ThrottledModel = require(Package.Components.Base.ThrottledModel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = {
    AssetStates: AssetDataProcessor.State,
    DisplayType: Fusion.UsedAs<"Inventory" | "Textless">,
    Disabled: Fusion.UsedAs<boolean>?,

    TextGradient: Fusion.Spring<number>,
    ViewportScale: Fusion.Spring<number>,
    [any]: any
}
local DefaultProperties: Properties = {
    HoverSpring = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local itemStates = scope:ItemProcessor(props)
    local amount = scope:Fallback(props.Amount, itemStates.Amount)

    return {
        Header = scope:Computed(function(use, scope: typeof(scope))
            local amount = use(amount)
            if type(amount) == "number" then
                if amount >= 1_000_000 then
                    return `{Utils.convertNumber(amount)}x`
                end
                return `{Utils.formatNumber(amount)}x`
            elseif type(amount) == "table" then
                local min, max = amount[1], amount[2]
                return `{min}-{max}x`
            end
            return amount or ""
        end),
        Content = {
            Viewport = scope:AssetIcon({
                Size = UDim2.fromScale(0.8, 0.8),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AssetStates = itemStates,
                ImageColor3 = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Disabled) then
                        return Colors.Gray
                    end
                    return Colors.White
                end),
                HideText = true,
                ZIndex = 4,

                [Children] = scope:New "UIScale" {
                    Scale = props.ViewportScale
                }
            })
        }
    }
end
