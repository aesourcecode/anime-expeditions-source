-- A row of PrimaryButtons, one per option, with its Image as the icon
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = Block.Properties & {
    Selected: Fusion.UsedAs<string?>,
    Options: Fusion.UsedAs<{ {} }>,
    OnSelect: (optionName: string) -> (),
    GetOptionTooltip: (option: {}, isSelected: Fusion.UsedAs<boolean>) -> any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 8)
}

local OPTION_SIZE = UDim2.fromOffset(150, 44)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Block({
        Size = props.Size,
        AutomaticSize = props.AutomaticSize,
        FillDirection = props.FillDirection,
        HorizontalAlignment = props.HorizontalAlignment,
        Padding = props.Padding,

        [Children] = scope:ForPairs(props.Options, function(use, scope: typeof(scope), index: number, option)
            local optionName = option.Name
            local gradient = Colors.Gradients[option.Gradient or ""] or Colors.Gradients.Grey
            local isSelected = scope:Computed(function(use)
                return use(props.Selected) == optionName
            end)

            return index,
                scope:PrimaryButton({
                    Size = OPTION_SIZE,
                    Text = option.DisplayName,
                    TextSize = 18,
                    Icon = option.Image,
                    Gradient = scope:Switch(isSelected)({
                        [true] = scope:ScrollingGradient({
                            ColorSequence = gradient,
                            Keypoints = 3
                        }),
                        Default = Colors.Gradients.Grey
                    }),
                    Outlined = isSelected,
                    BackgroundTransparency = scope:Switch(isSelected)({
                        [true] = 0,
                        Default = 0.4
                    }),
                    LayoutOrder = index,

                    [Keys.Tooltip] = props.GetOptionTooltip(option, isSelected),
                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    [OnEvent("Activated")] = function()
                        props.OnSelect(optionName)
                    end
                })
        end)
    })
end
