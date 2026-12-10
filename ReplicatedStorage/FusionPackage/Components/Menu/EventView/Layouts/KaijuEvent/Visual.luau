local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local Components = {
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AlchemyCircle = require(Package.Components.Decals.AlchemyCircle),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

-- Unboxed artwork, shared by the event showcases and evolution recipe. Model previews
-- stay mounted while AssetModel loads, including item models.
return function(scope, props)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local kind = props.Kind or "Item"
    local isUnit = kind == "Unit" or kind == "Evolution"
    local wantsModel = props.DisplayMode == "Model" or isUnit
    local gradient = props.Gradient or Colors.Gradients.Kaiju
    local intro = props.IntroSpring or scope:Intro(8)
    local info = scope:AssetInfo(props.Asset)
    local modelAsset = scope:Computed(function(use)
        if wantsModel and use(info.Info) then
            return use(props.ModelAsset) or use(props.Asset)
        end
    end)
    local loadedModel = scope:AssetModel(modelAsset)
    local model = scope:Computed(function(use)
        local value = use(loadedModel)
        return if value and value:IsA("Model") then value else nil
    end)
    local hasAsset = scope:IsFilled(info.Info)
    local hasImage = scope:Computed(function(use)
        local image = use(info.Image)
        return image ~= nil and image ~= ""
    end)
    local hasVisual = scope:Or(scope:IsValid(model), hasImage)
    local viewportSize = scope:Value(Vector2.new(1, 1))
    local modelBounds = scope:Computed(function(use)
        local value = use(model)
        if not value or not value:IsA("Model") then
            return
        end

        local bounds, size = value:GetBoundingBox()
        local offset = use(info.ViewportOffset) or CFrame.identity
        local center = offset:PointToWorldSpace(value:GetPivot():PointToObjectSpace(bounds.Position))

        return { Size = size, Center = center }
    end)
    local cameraRotation = props.CameraRotation or math.pi / 10
    local cameraFitRotation = props.CameraFitRotation or cameraRotation
    local fittedCameraDistance = props.CameraDistance
        or scope:Computed(function(use)
            local bounds = use(modelBounds)
            if not bounds then
                return 10
            end

            -- Fit the actual preview slot so tall and wide assets share the same
            -- headroom.
            local size = bounds.Size
            local viewport = use(viewportSize)
            local aspect = math.max(viewport.X / math.max(viewport.Y, 1), 0.25)
            local rotation = use(cameraFitRotation)
            local width = math.abs(math.cos(rotation)) * size.X + math.abs(math.sin(rotation)) * size.Z
            local depth = math.abs(math.sin(rotation)) * size.X + math.abs(math.cos(rotation)) * size.Z
            local halfFieldOfView = math.tan(math.rad(16))
            local fill = props.ModelFill or 0.9
            local depthPadding = props.CameraDepthPadding or (if isUnit then 0.08 else 0.35)

            return math.max(size.Y / (2 * halfFieldOfView * fill), width / (2 * halfFieldOfView * aspect * fill))
                + depth * depthPadding
        end)
    local cameraDistance = if props.CameraDistanceScale
        then scope:Computed(function(use)
            return use(fittedCameraDistance) * use(props.CameraDistanceScale)
        end)
        else fittedCameraDistance
    local cameraOffset = props.CameraOffset
        or scope:Computed(function(use)
            local bounds = use(modelBounds)
            return if bounds
                then Vector3.new(0, bounds.Center.Y + (if isUnit then bounds.Size.Y * 0.03 else 0), 0)
                else Vector3.zero
        end)

    return scope:New "Frame" {
        Name = props.Name or "KaijuVisual_" .. kind,
        Size = props.Size or UDim2.new(1, 0, 0, 180),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        BackgroundTransparency = 1,
        ClipsDescendants = props.ClipsDescendants == true,

        [Children] = {
            scope:SoftGlow({
                Size = UDim2.fromScale(0.88, 0.88),
                Position = UDim2.fromScale(0.5, 0.52),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageGradient = gradient,
                ImageTransparency = props.GlowTransparency or 0.65,
                Visible = hasVisual,
                ZIndex = -20
            }),
            if props.HideCircle ~= true
                then scope:AlchemyCircle({
                    Size = UDim2.fromScale(0.82, 0.82),
                    SizeConstraint = Enum.SizeConstraint.RelativeYY,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ImageGradient = gradient,
                    ImageTransparency = props.CircleTransparency or 0.78,
                    Rotation = props.CircleRotation or -15,
                    Visible = hasVisual,
                    ZIndex = -10
                })
                else nil,
            if wantsModel
                then scope:ModelDisplay({
                    Size = props.ModelSize or UDim2.fromScale(1, 1),
                    Position = props.ModelPosition or UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Model = model,
                    ModelOffset = info.ViewportOffset,
                    CameraDistance = cameraDistance,
                    CameraOffset = cameraOffset,
                    CameraRotation = cameraRotation,
                    FieldOfView = 32,
                    Animated = isUnit,
                    IntroSpring = intro,
                    ZIndex = 1,
                    GradientTransparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.9, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    }),

                    [Out("AbsoluteSize")] = viewportSize
                })
                else nil,
            scope:Computed(function(use, scope)
                if wantsModel and use(model) then
                    if props.ShowAssetBadge and use(hasAsset) then
                        return scope:AssetIcon({
                            Name = "KaijuAssetBadge",
                            Asset = props.Asset,
                            Size = UDim2.fromOffset(36, 36),
                            Position = UDim2.fromScale(0.85, 0.85),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            HideText = true,
                            HasTooltip = true,
                            ZIndex = 5
                        })
                    end
                    return
                end
                if use(hasAsset) and use(hasImage) then
                    return scope:AssetIcon({
                        Name = "KaijuAssetIcon",
                        Asset = props.Asset,
                        Size = UDim2.fromScale(0.82, 0.82),
                        SizeConstraint = Enum.SizeConstraint.RelativeYY,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        HideText = true,
                        HasTooltip = true,
                        IntroSpring = intro,
                        Shining = true,
                        ZIndex = 1
                    })
                end
            end)
        }
    }
end
