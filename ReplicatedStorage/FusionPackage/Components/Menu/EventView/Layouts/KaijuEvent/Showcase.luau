local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local UI = require(script.Parent.UI)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Visual = require(script.Parent.Visual),
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo),
    Button = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Checkered = require(Package.Components.Patterns.Checkered),
    Icon = require(Package.Components.Icons.Icon_26px)
}

type Properties = {
    Title: Fusion.UsedAs<string>,
    Tag: Fusion.UsedAs<string>?,
    Subtitle: Fusion.UsedAs<string>?,
    OnActivated: (() -> ())?,
    Horizontal: boolean?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local button = scope:Value()
    local states = scope:ButtonStates(button)
    local hover = states.HoverSelectionSpring
    local horizontal = props.Horizontal == true
    local gradient = props.Gradient or Colors.Gradients.Kaiju
    local assetInfo = scope:AssetInfo(props.Asset)
    local hasArtwork = scope:Computed(function(use)
        local image = use(assetInfo.Image)
        return (props.Kind == "Unit" and use(assetInfo.Info) ~= nil) or (image ~= nil and image ~= "")
    end)

    -- Styling
    local corner = UDim.new(0, 8)
    local content = scope:New "Frame" {
        Name = "ShowcaseSurface",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.Black,
        ClipsDescendants = true,

        [Children] = {
            scope:New "UICorner" { CornerRadius = corner },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.White,
                BackgroundTransparency = scope:Lerp(0.8, 0.65, hover),
                ZIndex = -30,

                [Children] = {
                    scope:New "UICorner" { CornerRadius = corner },
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new(1, 0),
                        Rotation = if horizontal then 0 else 90
                    }
                }
            },
            scope:Checkered({
                TileSize = UDim2.fromOffset(8, 8),
                ImageTransparency = 0.92,
                ZIndex = -20
            }),
            scope:Visual({
                Kind = props.Kind,
                Asset = props.Asset,
                ModelAsset = props.ModelAsset,
                DisplayMode = props.DisplayMode,
                Size = if horizontal then UDim2.new(0.5, 12, 1, -16) else UDim2.new(1, -32, 1, -132),
                Position = UDim2.fromOffset(if horizontal then 0 else 16, 8),
                CameraDistance = props.CameraDistance,
                CameraFitRotation = 0,
                CameraRotation = scope:Lerp(0, math.pi / 10, hover),
                CameraDistanceScale = scope:Lerp(1, 0.9, hover),
                ModelFill = 0.96,
                Gradient = gradient,
                HideCircle = horizontal,
                ShowAssetBadge = false
            }),
            UI.Well(scope, {
                UI.Caption(scope, props.Tag or "", {
                    TextGradient = gradient,
                    Size = UDim2.new(1, -32, 0, 20),
                    Position = UDim2.fromOffset(16, 12)
                }),
                UI.Heading(scope, props.Title, {
                    TextSize = if horizontal then 22 else 26,
                    Size = UDim2.new(1, -48, 0, if horizontal then 58 else 34),
                    Position = UDim2.fromOffset(16, 34),
                    TextYAlignment = Enum.TextYAlignment.Center
                }),
                UI.Label(scope, props.Subtitle or "", {
                    TextSize = 16,
                    TextTransparency = 0.1,
                    Size = UDim2.new(1, -32, 0, if horizontal then 64 else 24),
                    Position = UDim2.fromOffset(16, if horizontal then 96 else 70),
                    TextYAlignment = Enum.TextYAlignment.Top
                }),
                scope:Icon({
                    Icon = Images.Icons_26px.RightArrow,
                    Size = UDim2.fromOffset(24, 24),
                    Position = UDim2.new(1, -16, 1, -14),
                    AnchorPoint = Vector2.new(1, 1),
                    ImageGradient = gradient
                })
            }, {
                Name = "ShowcaseNameplate",
                Size = scope:Computed(function(use)
                    return if horizontal
                        then UDim2.new(if use(hasArtwork) then 0.52 else 1, -32, 1, -32)
                        else UDim2.new(1, -32, 0, 112)
                end),
                Position = scope:Computed(function(use)
                    return if horizontal
                        then UDim2.new(if use(hasArtwork) then 0.48 else 0, 16, 0, 16)
                        else UDim2.new(0, 16, 1, -128)
                end),
                BackgroundTransparency = 0.15,
                ZIndex = 5
            }),
            scope:Stroke({
                Thickness = 2,
                CornerRadius = corner,
                ZIndex = 10
            }),
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.White,
                Transparency = scope:Lerp(0.65, 0.1, hover),
                CornerRadius = corner,
                ZIndex = 10,

                [Children] = scope:New "UIGradient" { Color = gradient }
            }),
            scope:HoverStroke({
                Hovering = states.Hovering,
                CornerRadius = corner
            })
        }
    }

    return button:set(scope:Button({
        Name = props.Name or "KaijuShowcase",
        Size = props.Size,
        Position = props.Position,
        LayoutOrder = props.LayoutOrder,
        DisableScaling = true,
        Content = content,

        [OnEvent("Activated")] = props.OnActivated
    }))
end
