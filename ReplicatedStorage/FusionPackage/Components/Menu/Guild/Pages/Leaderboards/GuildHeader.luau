local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ItemLabel = require(Package.Components.Labels.ItemLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MemberIcon = require(Package.Components.Menu.Guild.Pages.Members.MemberIcon),
    MemberCount = require(Package.Components.Menu.Guild.MemberCount),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}
const StyledFrame = require("../../Frame")

type Properties = StyledFrame.Properties & {
    DisplayedStat: Fusion.UsedAs<string>,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 28),
        AutomaticSize = Enum.AutomaticSize.None,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 14),
                PaddingRight = UDim.new(0, 24)
            },
            Padding = scope:New "Frame" {
                Size = UDim2.fromOffset(42, 0),
                BackgroundTransparency = 1
            },
            Name = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Guild Name",
                TextSize = 16,
                TextTransparency = 0.75,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Owner = scope:StyledTextLabel({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Rank",
                TextSize = 16,
                TextTransparency = 0.75,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 20
            }),
            Stat = scope:StyledTextLabel({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = props.DisplayedStat,
                TextSize = 16,
                TextTransparency = 0.75,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 30
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.new(1, -4, 1, 0),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = Colors.Black,

            [Children] = {
                scope:New "UIGradient" {
                    Transparency = NumberSequence.new(0, 1),
                    Rotation = 90
                },
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    })
end
