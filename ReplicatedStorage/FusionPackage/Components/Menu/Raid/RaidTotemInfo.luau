local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = MapProcessor.Properties & {
    MapStates: MapProcessor.State?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromOffset(360, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates: MapProcessor.State = props.MapStates or scope:MapProcessor(props)
    local itemStates = scope:ItemProcessor({
        Asset = scope:Output(string.format, "%sTotem", mapStates.MapName)
    })
    local clampedAmount = scope:Output(math.clamp, itemStates.OwnedAmount, 0, itemStates.InventoryLimit)
    local totemMultiplier = 10
    local totalMultiplier = scope:Computed(function(use, scope: typeof(scope))
        local totemMultiplier = use(totemMultiplier)
        local clampedAmount = use(clampedAmount) or 0
        return clampedAmount * totemMultiplier
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = mapStates.GamemodeGradient

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:AssetIcon({
                Size = UDim2.fromOffset(80, 80),
                Asset = itemStates.Asset,
                HasTooltip = true
            }),
            Text = scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 2),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Name = scope:Block({
                        Size = UDim2.new(1, 0, 0, 24),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        [Children] = {
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(string.format, "+%i%% Damage", totalMultiplier),
                                TextSize = 24,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Output(
                                    string.format,
                                    "%i/%i Raid Totems",
                                    clampedAmount,
                                    itemStates.InventoryLimit
                                ),
                                TextSize = 18,
                                TextTransparency = 0.5,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true
                            })
                        }
                    }),
                    Description = scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local totalMultiplier = use(totalMultiplier) or 0
                            local formattedValue = string.format("%.2fx", 1 + totalMultiplier / 100)
                            return `Units gain a {formattedValue} damage buff in this raid!`
                        end),
                        TextSize = 18,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 10
                    })
                }
            })
        },
        Styling = {
            props.Styling,

            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3 or Colors.DarkerGray,
                BackgroundTransparency = props.BackgroundTransparency or 0.25,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius,
                ZIndex = 20
            }),
            scope:Stroke({
                Thickness = 2,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
