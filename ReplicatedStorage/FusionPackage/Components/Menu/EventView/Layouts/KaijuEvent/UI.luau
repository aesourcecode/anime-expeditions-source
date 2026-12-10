local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Black = require(Package.Components.Base.StyledBlock.Themed.Black),
    Outlined = require(Package.Components.Base.StyledBlock.Themed.Outlined),
    Block = require(Package.Components.Base.Block),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay)
}

local UI = {}

UI.Layout = table.freeze({
    PageWidth = 1280,
    PageHeight = 700,
    Margin = 32,
    Top = 18,
    Bottom = 688,
    Width = 1216,
    LeftWidth = 736,
    RightX = 792,
    RightWidth = 456,
    Gap = 16,
    Inset = 16,
    ButtonHeight = 52,
    HeaderHeight = 78
})

function UI.Copy(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, Components)
    return scope:StyledTextLabel({
        Name = props.Name,
        Size = props.Size,
        Position = props.Position,
        LayoutOrder = props.LayoutOrder,
        AutomaticSize = props.AutomaticSize,
        Text = props.Text,
        TextSize = props.TextSize or 20,
        TextScaled = false,
        FontFace = if props.Body
            then Font.fromName("Montserrat", props.Weight or Enum.FontWeight.SemiBold)
            else Font.fromEnum(Enum.Font.FredokaOne),
        TextColor3 = props.Color or Colors.White,
        TextGradient = props.Gradient,
        TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left,
        TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center,
        TextWrapped = props.TextWrapped or false,
        StrokeThickness = 2
    })
end

function UI.Identity(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, UI, Components)
    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(420, 70),
        Position = props.Position,
        AutomaticSize = if props.TopAligned then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
        BackgroundTransparency = 1,
        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = if props.TopAligned then UDim2.new() else UDim2.fromScale(0, 0.5),
            AnchorPoint = if props.TopAligned then Vector2.zero else Vector2.new(0, 0.5),
            Padding = UDim.new(0, 0),
            [Children] = {
                scope:Copy({
                    Text = props.Title,
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextSize = props.TitleSize or 30,
                    Gradient = props.Gradient
                }),
                scope:Copy({
                    Text = props.Subtitle,
                    LayoutOrder = 10,
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextSize = 20,
                    Body = true,
                    TextWrapped = true,
                    Color = Color3.fromRGB(209, 227, 231)
                })
            }
        })
    }
end

-- Inventory identity: rarity/type above the asset name, in one content-sized group.
function UI.AssetIdentity(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, State, Components)
    local asset = scope:AssetInfoProcessor(props.Asset)
    local gradient = scope:ScrollingGradient({
        ColorSequence = asset.Gradient,
        Keypoints = 3,
        StepTime = 1 / 25
    })

    return scope:Block({
        Name = "AssetIdentity",
        Size = props.Size or UDim2.fromScale(1, 0),
        Position = props.Position,
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            scope:FlowLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use)
                    return `{use(asset.Rarity) or ""} {use(asset.Type) or ""}`
                end),
                TextSize = props.SubHeaderTextSize or 18,
                TextGradient = gradient,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = asset.DisplayName,
                TextSize = props.TextSize or 28,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
                LayoutOrder = 10
            })
        }
    })
end

-- A contained inventory preview, with the native window and a fitted model.
function UI.UnitPreview(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, State, Components)
    local unit = scope:UnitProcessor({ Asset = props.Asset })
    local bounds = scope:Value(Vector3.new(4, 6, 4))
    local center = scope:Value(Vector3.zero)
    local displaySize = scope:Value(Vector2.one)
    local intro = scope:Intro(8)
    local distance = scope:Computed(function(use)
        local size = use(displaySize)
        local extent = use(bounds)
        local aspect = math.max(size.X / math.max(size.Y, 1), 0.2)
        local framing = math.max(extent.Y, extent.X / aspect)
        return framing * 0.48 / math.tan(math.rad(18)) + extent.Z * 0.5
    end)

    return scope:PreviewWindow({
        Name = props.Name or "UnitPreview",
        Size = props.Size,
        Position = props.Position,
        LayoutOrder = props.LayoutOrder,
        Gradient = unit.Gradient,
        HeaderText = unit.Name,
        SubHeaderText = scope:Computed(function(use)
            return `{use(unit.Rarity) or ""} Unit`
        end),

        Content = scope:New "Frame" {
            Name = "Portrait",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            LayoutOrder = 10,
            [Out("AbsoluteSize")] = displaySize,

            [Children] = {
                scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                scope:ModelDisplay({
                    Name = "UnitModel",
                    Size = UDim2.fromScale(1, 1),
                    Model = unit.Model,
                    ModelOffset = unit.ViewportOffset,
                    Accessory = unit.Accessory,
                    CameraOffset = center,
                    CameraDistance = distance,
                    CameraRotation = props.Rotation or 0,
                    FieldOfView = 36,
                    IntroSpring = intro,
                    Ambient = Color3.fromRGB(210, 210, 210),
                    LightColor = Color3.fromRGB(200, 200, 200),
                    GradientTransparency = NumberSequence.new(0),
                    HasShadow = true,

                    OnModelCreated = function(_, model)
                        local box, size = model:GetBoundingBox()
                        center:set(box.Position)
                        bounds:set(size)
                    end
                })
            }
        }
    })
end

function UI.StageUnit(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, State, Components)
    local intro = scope:Intro(7, 0.85)
    local unitStates = props.UnitStates or scope:UnitProcessor({ Asset = props.Asset })
    local deviceScale = scope:DeviceScale()
    local modelScale = scope:Computed(function(use)
        -- Camera-space models need the same additional fit as their 2D anchors.
        local fit = if props.UIScale then math.min(1, use(props.UIScale) / math.max(use(deviceScale), 0.01)) else 1
        return (use(props.Scale) or 1) * fit
    end)
    return scope:ViewportModel({
        Model = unitStates.Model,
        Accessory = unitStates.Accessory,
        Animation = props.Animation,
        Size = props.Size or UDim2.fromOffset(500, 560),
        Position = props.Position,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Scale = modelScale,
        Distance = scope:Lerp((props.Distance or 5.5) + 0.45, props.Distance or 5.5, intro),
        ViewportOffset = unitStates.ViewportOffset,
        CameraOffset = unitStates.CameraOffset,
        CameraFOV = unitStates.CameraFOV,
        Offset = scope:Lerp(
            CFrame.new(0, -0.2, 0) * CFrame.Angles(0, (props.Rotation or 0) + 0.12, 0),
            CFrame.Angles(0, props.Rotation or 0, 0),
            intro
        ),
        Animated = true,
        DisableEffects = props.DisableEffects,
        LightColor = props.LightColor,
        LightBrightness = props.LightBrightness or 0.08,
        OutlineColor = props.OutlineColor,
        OutlineTransparency = props.OutlineTransparency
    })
end

function UI.Tray(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, Components)
    return scope:New "Frame" {
        Name = props.Name or "FramedContent",
        Size = props.Size,
        LayoutOrder = props.LayoutOrder,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        [Children] = {
            Surface = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                ZIndex = -1,
                Styling = if props.Neutral
                    then scope:Black({
                        BackgroundTransparency = 0.08,
                        StrokeTransparency = 0.35,
                        CornerRadius = UDim.new(0, 8)
                    })
                    else scope:Outlined({
                        BackgroundTransparency = 0.04,
                        StrokeTransparency = 0.35,
                        CornerRadius = UDim.new(0, 8),
                        Gradient = props.Gradient or Colors.Gradients.Kaiju
                    })
            }),
            Content = props.Content
        }
    }
end

function UI.Action(parentScope: Fusion.Scope, props)
    local scope = innerScope(parentScope, Fusion, Components)
    return scope:PrimaryButton({
        Name = props.Name,
        LayoutOrder = props.LayoutOrder,
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = Vector2.zero,
        Text = props.Text,
        TextSize = props.TextSize or 22,
        Icon = props.Icon,
        Gradient = props.Gradient or Colors.Gradients.Kaiju,
        Disabled = props.Disabled,
        Outlined = props.Outlined,
        [OnEvent("Activated")] = props.OnActivated
    })
end

return UI
