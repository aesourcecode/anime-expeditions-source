local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)

local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Checkered = require(Package.Components.Patterns.Checkered),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    NativeAssetIcon = require(Package.Components.Icons.AssetIcon)
}

local function text(scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    return scope:StyledTextLabel(Utils.merge(props, {
        TextSize = props.TextSize or 20,
        TextColor3 = props.Color or Colors.White,
        TextGradient = props.Gradient,
        TextScaled = false,
        TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left,
        TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center,
        FontFace = props.FontFace or if props.Body
            then Font.fromName("Montserrat", Enum.FontWeight.Bold)
            else Font.fromEnum(Enum.Font.FredokaOne),
        StrokeThickness = props.StrokeThickness or 2.5
    }))
end

local function surface(scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    local gradient = props.Gradient or Colors.Gradients.Kaiju
    return scope:New "Frame" {
        Name = props.Name or "ThemedSurface",
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        ZIndex = props.ZIndex,
        BackgroundColor3 = Color3.fromRGB(72, 72, 72),
        BorderSizePixel = 0,
        ClipsDescendants = props.ClipsDescendants,
        [Children] = {
            scope:New "UICorner" { CornerRadius = UDim.new(0, 10) },
            scope:New "UIGradient" { Color = gradient, Rotation = 65 },
            scope:Checkered({
                ImageColor3 = Colors.Black,
                ImageTransparency = 0.86,
                TileSize = UDim2.fromOffset(6, 6),
                CornerRadius = UDim.new(0, 10),
                ZIndex = 0
            }),
            scope:Stroke({
                Thickness = 3,
                Color = Colors.Black,
                CornerRadius = UDim.new(0, 10)
            }),
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Color3.fromRGB(110, 110, 110),
                CornerRadius = UDim.new(0, 8),
                [Children] = scope:New "UIGradient" { Color = gradient, Rotation = 65 }
            }),
            props.Content,
            props[Children]
        }
    }
end

local function unit(scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    local model = scope:AssetModel(props.Asset)
    local center = scope:Value(Vector3.zero)
    local distance = scope:Value(12)
    local size = props.Size or UDim2.fromOffset(500, 500)
    local cameraDistance = scope:Computed(function(use)
        return use(distance) / (use(props.Zoom) or 1)
    end)

    return scope:ModelDisplay({
        Size = size,
        Position = props.Position or UDim2.new(),
        AnchorPoint = props.AnchorPoint or Vector2.zero,
        ZIndex = props.ZIndex,
        Model = model,
        CameraOffset = center,
        CameraDistance = cameraDistance,
        CameraRotation = props.Rotation or 0,
        FieldOfView = 32,
        IntroSpring = props.IntroSpring or scope:Intro(10),
        HasShadow = true,
        GradientTransparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.88, 0),
            NumberSequenceKeypoint.new(1, 1)
        }),
        OnModelCreated = function(_, loaded)
            local box, bounds = loaded:GetBoundingBox()
            local target = loaded:GetPivot():PointToObjectSpace(box.Position)
            local actualSize = Fusion.peek(size)
            local aspect = if actualSize.Y.Offset > 0
                then math.max(actualSize.X.Offset / actualSize.Y.Offset, 0.35)
                else 1
            local extent = math.max(bounds.Y, bounds.X / aspect)
            center:set(target)
            distance:set(extent * 0.55 / math.tan(math.rad(16)) + bounds.Z * 0.5)
        end
    })
end

local function assetIcon(scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    return scope:Computed(function(use, scope)
        local asset = use(props.Asset)
        local info = asset and ((use(Dependencies.Assets) or {})[asset] or Dependencies.Information.Assets[asset])
        if not info then
            return nil
        end
        if
            info.Type ~= "Unit"
            and (info.Icon == nil or info.Icon == "")
            and (info.Image == nil or info.Image == "")
        then
            return nil
        end
        return scope:NativeAssetIcon(props)
    end)
end

return {
    Components = {
        Frame = Components.Frame,
        Text = text,
        Surface = surface,
        Unit = unit,
        EventAssetIcon = assetIcon
    }
}
