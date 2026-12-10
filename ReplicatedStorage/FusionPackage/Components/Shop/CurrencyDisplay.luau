local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ItemTooltip = require(Package.Components.Tooltips.AssetTooltip.Item)
}

type Properties = {
    Currency: Fusion.UsedAs<string>,
    Amount: Fusion.UsedAs<number?>,
    Suffix: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local textSize = props.TextSize or 24
    local amount = scope:Fallback(props.Amount, scope:KeyOf(Dependencies.ItemData, props.Currency, "Amount"))
    local backgroundColor3 = props.BackgroundColor3 or Colors.Black

    return scope:StyledBlock({
        Name = props.Name,
        Size = props.Size or UDim2.fromOffset(0, 48),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.X,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        ZIndex = props.ZIndex,
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local textSize = use(textSize)
                    local offsetSize = textSize * 48 / 24
                    return UDim2.fromOffset(offsetSize, offsetSize)
                end),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:AssetIcon({
                        Size = UDim2.fromScale(64 / 48, 64 / 48),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Asset = props.Currency,
                        LayoutOrder = 1
                    })
                }
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local amount = use(amount) or 0
                    local suffix = use(props.Suffix)
                    local formattedAmount = Utils.formatNumber(amount)

                    if suffix then
                        formattedAmount ..= ` {suffix}`
                    end
                    return formattedAmount
                end),
                TextSize = textSize,
                TextYAlignment = Enum.TextYAlignment.Center,
                FontFace = props.FontFace,
                ZIndex = 10,
                LayoutOrder = 2,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingRight = UDim.new(0, 24)
                    }
                }
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Color = ColorSequence.new(backgroundColor3, Colors.Black)
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.Black,
                CornerRadius = UDim.new(1, 0)
            }),
            scope:ButtonBase({
                Size = UDim2.fromScale(1, 1),

                [OnEvent("Activated")] = function()
                    Actions.PromptObtainments(peek(props.Currency))
                end,

                [Keys.TooltipPosition] = props[Keys.TooltipPosition],
                [Keys.Tooltip] = props[Keys.Tooltip] or function(scope: typeof(scope))
                    local scope = innerScope(scope, Components)

                    return scope:ItemTooltip({
                        Asset = props.Currency,
                        ShowObtainments = true
                    })
                end
            })
        },

        [Children] = {
            props[Children]
        }
    })
end
