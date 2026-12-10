local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    DifficultyButton = require(Package.Components.Base.Button.Difficulty),
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    StageHeader = require(Package.Components.Menu.MapSelection.StageHeader)
}

export type Properties = StyledBlock.Properties & {
    QueueData: Fusion.UsedAs<Types.QueueData?>,
    MapStates: QueueDataProcessor.State?,
    ImageTransparency: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    DisableIntro: boolean?,

    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    PaddingTop: Fusion.UsedAs<UDim>?,
    PaddingBottom: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    ImageTransparency = 0.5,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8),

    PaddingTop = UDim.new(0, 24),
    PaddingBottom = UDim.new(0, 24),
    PaddingLeft = UDim.new(0, 16),
    PaddingRight = UDim.new(0, 16)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local mapStates: QueueDataProcessor.State = props.MapStates or scope:QueueDataProcessor(props.QueueData)
    local _hasDifficulty = scope:IsValid(mapStates.Difficulty, "string")

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = props.PaddingTop,
                PaddingBottom = props.PaddingBottom,
                PaddingLeft = props.PaddingLeft,
                PaddingRight = props.PaddingRight
            },
            scope:StageHeader({
                Size = scope:Switch(props.AutomaticSize)({
                    Default = UDim2.fromScale(1, 0),
                    [Enum.AutomaticSize.None] = UDim2.fromScale(1, 1)
                }),
                AutomaticSize = props.AutomaticSize,
                VerticalAlignment = props.VerticalAlignment,
                Header = mapStates.GamemodeDisplayName,
                Title = mapStates.Label,
                Subtitle = mapStates.DifficultyLabel,
                Gradient = mapStates.GamemodeGradient,
                SubtitleGradient = mapStates.DifficultyGradient,
                DisableIntro = props.DisableIntro,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        },
        Styling = {
            props.Styling,

            scope:Image({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.Black,
                Image = scope:Fallback(mapStates.PreviewImage, ""),
                ImageTransparency = props.ImageTransparency,
                ScaleType = Enum.ScaleType.Crop,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }),
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.White,
                Transparency = 0.95,
                CornerRadius = props.CornerRadius
            }),
            scope:Stroke({
                Thickness = 2,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
