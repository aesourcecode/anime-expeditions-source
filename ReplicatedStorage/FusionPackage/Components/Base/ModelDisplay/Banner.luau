local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BannerProcessor = require(Package.Components.Processors.Banner),
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo),
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    SkinProcessor = require(Package.Components.Processors.Asset.Skin),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote)
}

export type Properties = {
    Accessory: index<ModelDisplay.Properties, "Accessory">,
    Ambient: index<ModelDisplay.Properties, "Ambient">,
    AnchorPoint: index<ModelDisplay.Properties, "AnchorPoint">,
    Animated: index<ModelDisplay.Properties, "Animated">,
    Animation: index<ModelDisplay.Properties, "Animation">,
    AnimationPriority: index<ModelDisplay.Properties, "AnimationPriority">,
    AnimationSpeed: index<ModelDisplay.Properties, "AnimationSpeed">,
    AutomaticSize: index<ModelDisplay.Properties, "AutomaticSize">,
    BackgroundColor3: index<ModelDisplay.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<ModelDisplay.Properties, "BackgroundTransparency">,
    CameraDistance: index<ModelDisplay.Properties, "CameraDistance">,
    CameraOffset: index<ModelDisplay.Properties, "CameraOffset">,
    CameraRotation: index<ModelDisplay.Properties, "CameraRotation">,
    ClipsDescendants: index<ModelDisplay.Properties, "ClipsDescendants">,
    CornerRadius: index<ModelDisplay.Properties, "CornerRadius">,
    FieldOfView: index<ModelDisplay.Properties, "FieldOfView">,
    FitModel: index<ModelDisplay.Properties, "FitModel">,
    FitModelScale: index<ModelDisplay.Properties, "FitModelScale">,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientTransparency: index<ModelDisplay.Properties, "GradientTransparency">,
    HasShadow: index<ModelDisplay.Properties, "HasShadow">,
    Hidden: Fusion.UsedAs<boolean>?,
    HiddenTags: index<ModelDisplay.Properties, "HiddenTags">,
    HorizontalFieldOfView: index<ModelDisplay.Properties, "HorizontalFieldOfView">,
    ImageColor3: index<ModelDisplay.Properties, "ImageColor3">,
    ImageTransparency: index<ModelDisplay.Properties, "ImageTransparency">,
    InputSink: index<ModelDisplay.Properties, "InputSink">,
    Interactable: index<ModelDisplay.Properties, "Interactable">,
    IntroSpring: index<ModelDisplay.Properties, "IntroSpring">,
    LabelPosition: Fusion.UsedAs<UDim2>?,
    LayoutOrder: index<ModelDisplay.Properties, "LayoutOrder">,
    LightColor: index<ModelDisplay.Properties, "LightColor">,
    LightDirection: index<ModelDisplay.Properties, "LightDirection">,
    Model: index<ModelDisplay.Properties, "Model">,
    ModelOffset: index<ModelDisplay.Properties, "ModelOffset">,
    Name: Fusion.UsedAs<string>?,
    OnModelCreated: index<ModelDisplay.Properties, "OnModelCreated">,
    Position: index<ModelDisplay.Properties, "Position">,
    Rotation: index<ModelDisplay.Properties, "Rotation">,
    RotationOffset: index<ModelDisplay.Properties, "RotationOffset">,
    ShadowTransparency: index<ModelDisplay.Properties, "ShadowTransparency">,
    Size: index<ModelDisplay.Properties, "Size">,
    SizeConstraint: index<ModelDisplay.Properties, "SizeConstraint">,
    SubLabel: Fusion.UsedAs<string>?,
    Visible: index<ModelDisplay.Properties, "Visible">,
    ZIndex: index<ModelDisplay.Properties, "ZIndex">,
    [any]: any
}
local DefaultProperties = {
    TextSize = 24
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetInfo = scope:AssetInfo(props.Name)
    local assetStates = scope:Computed(function(use, scope: typeof(scope))
        local assetType = use(assetInfo.Type)

        if assetType == "Unit" then
            return scope:UnitProcessor({
                Asset = props.Name,
                ModelRepresentation = if props.OnModelCreated == nil and props.Accessory == nil
                    then "Viewport"
                    else nil
            })
        elseif assetType == "Skin" then
            return scope:SkinProcessor({
                Asset = props.Name
            })
        elseif assetType == "Emote" then
            return scope:EmoteProcessor({
                Asset = props.Name
            })
        end
    end)
    local model = scope:Switch(assetInfo.Type)({
        Default = scope:Flatten(scope:KeyOf(assetStates, "Model")),
        Emote = scope:PlayerModel(Players.LocalPlayer.UserId)
    })
    local viewportOffset = scope:Flatten(scope:KeyOf(assetStates, "ViewportOffset"))
    local animation = scope:Flatten(scope:KeyOf(assetStates, "Animation"))
    local hasSubLabel = scope:IsValid(props.SubLabel)

    -- Styling
    local intro = scope:Intro(12)
    local imageTransparency = props.ImageTransparency or 0
    local transparency = scope:Lerp(1, imageTransparency, intro)

    return scope:ModelDisplay(Utils.merge(props, {
        Model = model,
        ModelOffset = viewportOffset,
        Animation = animation,
        ImageTransparency = scope:Switch(props.Hidden)({
            Default = transparency,
            [true] = 1
        }),
        ShadowTransparency = transparency,

        [Children] = {
            props[Children],

            Label = scope:Block({
                Size = UDim2.fromScale(0.5, 1),
                Position = props.LabelPosition or UDim2.fromScale(0.5, 0.5),
                AnchorPoint = scope:Lerp(Vector2.new(0.5, 0.55), Vector2.new(0.5, 0.5), intro),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                ZIndex = 10,

                [Children] = {
                    scope:Block({
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, -2),

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 48),
                                PaddingRight = UDim.new(0, 48),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.25, 0),
                                    NumberSequenceKeypoint.new(0.75, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                })
                            },
                            Name = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = assetInfo.Name,
                                TextSize = props.TextSize,
                                TextTransparency = transparency,
                                StrokeTransparency = transparency
                            }),
                            Rarity = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(string.format, "%s %s", assetInfo.Rarity, assetInfo.Type),
                                TextSize = scope:Computed(function(use, scope: typeof(scope))
                                    local textSize = use(props.TextSize)
                                    return textSize * 18 / 24
                                end),
                                TextGradient = scope:ScrollingGradient({
                                    ColorSequence = assetInfo.Gradient
                                }),
                                TextTransparency = transparency,
                                StrokeTransparency = transparency,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                GradientRotation = 0,
                                LayoutOrder = 10
                            }),
                            Padding = scope:New "Frame" {
                                Size = UDim2.fromOffset(0, 8),
                                BackgroundTransparency = 1,
                                LayoutOrder = 15
                            },
                            SubLabel = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasSubLabel) then
                                    return scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = props.SubLabel,
                                        TextSize = scope:Computed(function(use, scope: typeof(scope))
                                            local textSize = use(props.TextSize)
                                            return textSize * 18 / 24
                                        end),
                                        TextGradient = props.Gradient,
                                        GradientRotation = 90,
                                        TextTransparency = scope:Lerp(1, 0, intro),
                                        StrokeTransparency = transparency,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        LayoutOrder = 20
                                    })
                                end
                            end)
                        }
                    })
                }
            })
        }
    }))
end
