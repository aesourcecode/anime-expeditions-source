local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

type Properties = StyledBlock.Properties & {
    Currency: Fusion.UsedAs<string>,
    Amount: Fusion.UsedAs<number>?,
    TextSize: Fusion.UsedAs<number>?,
    TextGradient: Fusion.UsedAs<ColorSequence>?,
    IconSize: Fusion.UsedAs<UDim2>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 100, 1, 0),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = Colors.Black,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 2),

    IconSize = UDim2.fromOffset(56, 56),
    TextSize = 32
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local currency = props.Currency
    local amount = scope:Fallback(props.Amount, scope:AssetCount({ Asset = currency }))
    local assetStates = scope:AssetDataProcessor({ Asset = currency })

    -- Styling
    local gradient = scope:Switch(assetStates.AssetGradient)({
        Default = assetStates.AssetGradient,
        [Colors.Gradients.SolidWhite] = scope:KeyOf(Colors.Gradients, scope:Output(string.format, "%sText", currency))
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingRight = UDim.new(0, 32),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:AssetIcon({
                Size = props.IconSize,
                AssetStates = assetStates,
                HasTooltip = true,

                [Keys.TooltipPosition] = Vector2.new(0.5, 0)
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(0, props.TextSize),
                AutomaticSize = scope:Switch(props.AutomaticSize)({
                    [Enum.AutomaticSize.X] = Enum.AutomaticSize.X,
                    [Enum.AutomaticSize.XY] = Enum.AutomaticSize.X,
                    Default = Enum.AutomaticSize.None
                }),
                Text = scope:Output(Utils.formatNumber, amount),
                TextGradient = scope:Fallback(props.TextGradient or gradient, Colors.Gradients.White),
                TextSize = props.TextSize,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = scope:Switch(props.AutomaticSize)({
                            [Enum.AutomaticSize.None] = Enum.UIFlexMode.Fill,
                            [Enum.AutomaticSize.Y] = Enum.UIFlexMode.Fill,
                            Default = Enum.UIFlexMode.None
                        })
                    }
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = props.BackgroundColor3,

                [Children] = {
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.25, 0),
                            NumberSequenceKeypoint.new(0.75, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                }
            }
        }
    }))
end
