local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BuilderIcon = require(Package.Components.Icons.BuilderIcon)
local ButtonBase = require(Package.Components.Base.Button)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BuilderIcon = require(Package.Components.Icons.BuilderIcon)
}

export type Properties = ButtonBase.Properties & StyledBlock.Properties & {
    Text: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<BuilderIcon.Icon>,
    Filled: Fusion.UsedAs<boolean>?,
    Selected: Fusion.UsedAs<boolean>?,
    Inverted: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(36, 36),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(1, 0),

    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local hasText = scope:IsValid(props.Text)
    local hasIcon = scope:IsValid(props.Icon)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:StyledBlock(Utils.merge(props, {
        Size = scope:Switch(hasText)({
            [true] = UDim2.fromOffset(0, 36),
            [false] = UDim2.fromOffset(36, 36)
        }),
        AutomaticSize = scope:Switch(hasText)({
            [true] = Enum.AutomaticSize.X,
            [false] = Enum.AutomaticSize.None
        }),
        BackgroundTransparency = 1,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) then
                    return scope:BuilderIcon({
                        Size = UDim2.fromOffset(24, 24),
                        Icon = props.Icon,
                        ImageColor3 = scope:Switch(props.Inverted)({
                            Default = Colors.White,
                            [true] = Colors.RobloxBlack
                        }),
                        Filled = scope:Or(props.Filled, props.Selected)
                    })
                end
            end),
            Text = scope:Computed(function(use, scope: typeof(scope))
                if use(hasText) then
                    return scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = props.Text,
                        TextSize = 20,
                        StrokeThickness = 0,
                        Font = Enum.Font.BuilderSansExtraBold,
                        LayoutOrder = 10
                    })
                end
            end)
        },
        Styling = {
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 1,
                DisableScaling = true,
                ZIndex = -10,
                [Children] = {}
            }))),
            Highlight = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Selected) or (use(buttonStates.Hovering) and not use(buttonStates.Pressing)) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = scope:Switch(props.Inverted)({
                            Default = Colors.RobloxHighlight,
                            [true] = Colors.White
                        }),
                        BackgroundTransparency = scope:Switch(props.Inverted)({
                            Default = 0.92,
                            [true] = 0
                        }),

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                end
            end)
        },
        [Children] = {
            props[Children],

            scope:Computed(function(use, scope: typeof(scope))
                if not use(hasText) then
                    return scope:New "UIAspectRatioConstraint" {}
                end
            end)
        }
    }))
end
