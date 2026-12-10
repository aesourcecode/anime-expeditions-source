local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    TitleLabel = require(Package.Components.Labels.Title),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    WheelDesign = require(Package.Components.Decals.WheelDesign),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}

type Properties = ButtonBase.Properties & TitleProcessor.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,

    OnEquip: () -> (),
    OnUnequip: () -> (),
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 108),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local titleStates = scope:TitleProcessor(props)

    -- Styling
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = titleStates.AssetGradient
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 24)
            },
            scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:TitleLabel({
                        TitleStates = titleStates
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = titleStates.Description,
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 10
                    })
                }
            }),
            Equip = scope:PrimaryButton({
                Size = UDim2.fromOffset(180, 56),
                Gradient = scope:Switch(titleStates.Equipped)({
                    [false] = Colors.Gradients.Green,
                    [true] = Colors.Gradients.Red
                }),
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if not use(titleStates.Owned) then
                        return "Locked"
                    end
                    if use(titleStates.Equipped) then
                        return "Unequip"
                    end
                    return "Equip"
                end),
                TextSize = 22,
                Disabled = scope:Not(titleStates.Owned),
                LayoutOrder = 10,

                [OnEvent("Activated")] = scope:Switch(titleStates.Equipped)({
                    [false] = props.OnEquip,
                    [true] = props.OnUnequip
                })
            })
        },
        Styling = {
            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray,
                ZIndex = -25,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = ColorSequence.new(Colors.White, Colors.Black)
                    }
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.Black,
                CornerRadius = props.CornerRadius,
                ZIndex = 10
            }),
            scope:Stroke({
                Thickness = 2,
                Inset = 4,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius,
                ZIndex = 10
            }),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(titleStates.Equipped) then
                    return scope:Stroke({
                        Color = Colors.White,
                        Thickness = 2,
                        CornerRadius = props.CornerRadius,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scrollingGradient
                            }
                        }
                    })
                end
            end)
        }
    }))
end
