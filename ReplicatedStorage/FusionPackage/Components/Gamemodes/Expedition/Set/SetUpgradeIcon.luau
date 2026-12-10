local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
}

type Properties = StyledBlock.Properties & SetProcessor.Properties & {
    SetStates: SetProcessor.State?,
    Disabled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(28, 28),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local setStates: SetProcessor.State = props.SetStates or scope:SetProcessor(props)
    local isActive = scope:And(scope:Not(props.Disabled), setStates.IsActive)

    -- Styling
    local _intro = scope:Intro(12)
    local brightGradient = scope:Output(Utils.overlay, setStates.Gradient)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingBottom = UDim.new(0, 1)
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = setStates.UpgradeCount,
                TextSize = 18,
                TextTransparency = scope:Switch(isActive)({
                    Default = 0.5,
                    [true] = 0
                }),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            })
        },
        Styling = {
            scope:Frame({
                Size = UDim2.new(1, 0, 1, 0),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 0,
                BackgroundColor3 = scope:Switch(isActive)({
                    Default = Colors.DarkGray,
                    [true] = Colors.LightGray
                }),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Color = setStates.Gradient,
                        Rotation = 90
                    },
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 3,
                        Color = Colors.White,
                        Transparency = scope:Switch(isActive)({
                            Default = 0.75,
                            [true] = 0.5
                        }),
                        CornerRadius = UDim.new(1, 0),

                        [Children] = scope:New "UIGradient" {
                            Color = brightGradient,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 0.75),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            Rotation = 45
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Color = Colors.Black,
                        Transparency = 0,
                        CornerRadius = UDim.new(1, 0)
                    }),
                    ActiveShine = scope:Computed(function(use, scope: typeof(scope))
                        if use(isActive) then
                            return scope:Stroke({
                                Thickness = 3,
                                Inset = 3,
                                Color = Colors.White,
                                Transparency = 0.5,
                                CornerRadius = UDim.new(1, 0),
                                ZIndex = 10,

                                [Children] = scope:GradientShine({
                                    Color = brightGradient,
                                    Rotation = 45,
                                    Interval = 1,
                                    Speed = 0.5
                                })
                            })
                        end
                    end)
                }
            })
        },

        [Children] = scope:New "UIAspectRatioConstraint" {}
    }))
end
