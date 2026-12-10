local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    TextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State
type Properties = StyledBlock.Properties & {
    UnitStates: UnitStates,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Padding = UDim.new(0, 6),
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local unitStates: UnitStates = props.UnitStates

    -- Styling
    local gradient = Colors.Gradients.Yellow

    return scope:StyledBlock(Utils.merge(props, {
        Name = "",
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 1),
                PaddingBottom = UDim.new(0, 8)
            },
            Name = scope:StyledBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(unitStates.SkillDisplayName) or ""
                            local formattedName = Utils.color(Utils.weight(name, "ExtraBold"), Colors.White)
                            return `Attack  {formattedName}`
                        end),
                        TextColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextWrapped = true,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                },
                Styling = scope:RoundFrame({
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = props.CornerRadius,
                    CornerPosition = Vector2.new(0.5, 0)
                })
            }),
            Description = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local hitboxAoE = use(unitStates.HitboxType)
                            local hitboxSize = use(unitStates.HitboxSize)
                            local skillTicks = use(unitStates.SkillTicks) or 1
                            local skillDuration = use(unitStates.SkillDuration) or 1
                            local tickSuffix = if skillTicks ~= 1 then "s" else ""
                            local sizeText = if hitboxAoE ~= "Full" then ` (Size {hitboxSize})` else ""

                            local _formattedTicks = Utils.transparency(skillTicks, 0)
                            local formattedAoE = Utils.transparency(`{hitboxAoE} AoE`, 0)
                            local formattedDuration = Utils.transparency(Utils.roundNumber(skillDuration, 2), 0)
                            return `Deals {skillTicks} tick{tickSuffix} in a {formattedAoE}{sizeText} over {formattedDuration}s.`
                        end),
                        TextSize = 18,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextWrapped = true,
                        Processors = TextProcessors.Unit
                    })
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }
        },
        Overlay = {
            props.Overlay,

            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius
            }),
            scope:Stroke({
                Thickness = 2,
                Color = Colors.Black,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
