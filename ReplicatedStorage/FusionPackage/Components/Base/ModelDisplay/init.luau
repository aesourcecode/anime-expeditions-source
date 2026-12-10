local CollectionService = game:GetService("CollectionService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local xtypeof = require("@packages/Fusion").xtypeof
local Children = Fusion.Children
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    ThrottledModel = require(Package.Components.Base.ThrottledModel)
}

export type Properties = Frame.Properties & {
    Model: Fusion.UsedAs<Model?>,
    ModelOffset: Fusion.UsedAs<CFrame>?,
    CameraOffset: Fusion.UsedAs<Vector3>?,
    CameraRotation: Fusion.UsedAs<number>?,
    RotationOffset: Fusion.UsedAs<number>?,
    CameraDistance: Fusion.UsedAs<number>?,
    FieldOfView: Fusion.UsedAs<number>?,
    HorizontalFieldOfView: Fusion.UsedAs<number>?,
    FitModel: Fusion.UsedAs<boolean>?,
    FitModelScale: Fusion.UsedAs<number>?,
    Accessory: Fusion.UsedAs<string>?,
    Animation: Fusion.UsedAs<Animation>?,
    AnimationPriority: Fusion.UsedAs<Enum.AnimationPriority>?,
    AnimationSpeed: Fusion.UsedAs<number>?,
    IntroSpring: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,

    Ambient: Fusion.UsedAs<Color3>?,
    LightColor: Fusion.UsedAs<Color3>?,
    LightDirection: Fusion.UsedAs<Vector3>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ShadowTransparency: Fusion.UsedAs<number>?,
    GradientTransparency: Fusion.UsedAs<NumberSequence>?,
    HasShadow: Fusion.UsedAs<boolean>?,
    Animated: Fusion.UsedAs<boolean>?,
    OnModelCreated: ((scope: Fusion.Scope, model: Model) -> ())?,
    HiddenTags: Fusion.UsedAs<{ string }>?, -- parts with these tags are hidden on the model and its shadow
    [any]: any
}

-- Hides every part under `model` tagged with one of `tags`, returning how to put them
-- back
local function hideTaggedParts(model: Model, tags: { string }): () -> ()
    local restore = {}
    for _, tagged in model:GetDescendants() do
        local isTagged = false
        for _, tag in tags do
            if CollectionService:HasTag(tagged, tag) then
                isTagged = true
                break
            end
        end
        if not isTagged then
            continue
        end

        local objects = tagged:GetDescendants()
        table.insert(objects, tagged)
        for _, object in objects do
            if (object:IsA("BasePart") or object:IsA("Decal")) and object.Transparency < 1 then
                restore[object] = object.Transparency
                object.Transparency = 1
            end
        end
    end

    return function()
        for object, transparency in restore do
            object.Transparency = transparency
        end
    end
end
local function fitModelCamera(
    model: Model,
    rotation: number,
    fieldOfView: number,
    fitScale: number,
    viewportSize: Vector2
): CFrame
    local bounds, size = model:GetBoundingBox()
    local frame = CFrame.new(bounds.Position) * CFrame.Angles(0, rotation, 0)
    local halfVertical = math.tan(math.rad(fieldOfView) / 2) * fitScale
    local halfHorizontal = halfVertical * viewportSize.X / viewportSize.Y
    local distance = size.Magnitude / 2
    for x = -1, 1, 2 do
        for y = -1, 1, 2 do
            for z = -1, 1, 2 do
                local corner = bounds:PointToWorldSpace(size * Vector3.new(x, y, z) / 2)
                local point = frame:PointToObjectSpace(corner)
                distance = math.max(
                    distance,
                    point.Z + math.abs(point.X) / halfHorizontal,
                    point.Z + math.abs(point.Y) / halfVertical
                )
            end
        end
    end
    return frame * CFrame.new(0, 0, distance)
end

local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    CornerRadius = UDim.new(0, 12),
    FieldOfView = 32,
    Animated = true,

    CameraRotation = 0,
    RotationOffset = math.pi,
    CameraDistance = 8,

    Ambient = Color3.fromRGB(255, 252, 243),
    LightColor = Colors.White,
    LightDirection = Vector3.new(0, -2, -2),

    GradientTransparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1)
    })
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- debug.profilebegin("ModelDisplayInit")
    local intro = props.IntroSpring or 1
    local imageTransparency = props.ImageTransparency or 0
    local shadowTransparency = props.ShadowTransparency or imageTransparency
    local _isAnimated = scope:Fallback(props.Animated, true)

    -- The model and its shadow are separate copies, so both hide the same tagged parts.
    -- Only the model gets OnModelCreated
    local onModelCreated = props.OnModelCreated
    local onShadowModelCreated = nil
    if props.HiddenTags ~= nil then
        local function applyHiddenTags(modelScope: Fusion.Scope, model: Model)
            local modelScope = innerScope(modelScope, Fusion)
            local restore: (() -> ())? = nil

            modelScope:Observer(props.HiddenTags):onBind(function()
                if restore then
                    restore()
                    restore = nil
                end
                local tags = peek(props.HiddenTags)
                if tags and #tags > 0 then
                    restore = hideTaggedParts(model, tags)
                end
            end)
        end

        onShadowModelCreated = applyHiddenTags
        onModelCreated = function(modelScope: Fusion.Scope, model: Model)
            applyHiddenTags(modelScope, model)
            if props.OnModelCreated then
                props.OnModelCreated(modelScope, model)
            end
        end
    end

    local modelStates = scope:ThrottledModel({
        Model = props.Model,
        CFrame = props.ModelOffset,
        Accessory = props.Accessory,
        Animation = props.Animation,
        AnimationPriority = props.AnimationPriority,
        AnimationSpeed = props.AnimationSpeed,
        AnimationTimePosition = props.AnimationTimePosition,
        Animated = props.Animated,
        OnModelCreated = onModelCreated
    })

    -- Camera Framing
    local viewportSize = scope:Value(Vector2.zero)
    local fieldOfView = scope:Computed(function(use)
        local horizontalFieldOfView = use(props.HorizontalFieldOfView)
        local size = use(viewportSize)
        if horizontalFieldOfView == nil or size.X <= 0 or size.Y <= 0 then
            return use(props.FieldOfView)
        end

        -- Keep portrait scale tied to width when the window grows taller.
        local halfHorizontalAngle = math.rad(math.clamp(horizontalFieldOfView, 1, 120)) / 2
        local halfVerticalAngle = math.atan(math.tan(halfHorizontalAngle) * size.Y / size.X)
        return math.clamp(math.deg(halfVerticalAngle) * 2, 1, 120)
    end)

    local camera = scope:New "Camera" {
        CFrame = scope:Computed(function(use)
            local model = use(modelStates.Model)
            if not model then
                return CFrame.identity
            end

            local cameraRotation = use(props.CameraRotation) or 0
            local rotationOffset = use(props.RotationOffset) or math.pi
            local cameraDistance = use(props.CameraDistance) or 8
            local cameraOffset = use(props.CameraOffset) or CFrame.identity

            local alpha = 1 - use(intro)
            local introRotation = alpha * 0.5

            local size = use(viewportSize)
            if use(props.FitModel) and size.X > 0 and size.Y > 0 then
                local fitScale = math.clamp(use(props.FitModelScale) or 1, 0.01, 1)
                return fitModelCamera(
                    model,
                    rotationOffset + cameraRotation + introRotation,
                    use(fieldOfView),
                    fitScale,
                    size
                )
            end

            if typeof(cameraOffset) == "Vector3" then
                cameraOffset = CFrame.new(cameraOffset)
            end

            cameraDistance *= 1 + (alpha * 0.5)

            local baseCamera = cameraOffset * CFrame.new(0, 0, cameraDistance)

            local modelPosition = model:GetPivot().Position
            local focusDepth = (modelPosition - baseCamera.Position):Dot(baseCamera.LookVector)

            local focusPosition = baseCamera.Position + baseCamera.LookVector * focusDepth

            local focusFrame = CFrame.new(focusPosition) * baseCamera.Rotation

            local viewportRotation = rotationOffset + cameraRotation + introRotation

            return focusFrame * CFrame.Angles(0, viewportRotation, 0) * focusFrame:Inverse() * baseCamera
        end),

        FieldOfView = fieldOfView
    }

    if xtypeof(intro) == "State" and intro.kind == "Spring" then
        scope:Observer(props.Model):onChange(function()
            if peek(props.Model) then
                intro:setPosition(0)
            end
        end)
    end

    local component = scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            Model = scope:New "ViewportFrame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Ambient = props.Ambient,
                LightColor = props.LightColor,
                LightDirection = props.LightDirection,
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 1,
                ImageColor3 = props.ImageColor3,
                ImageTransparency = scope:Lerp(1, imageTransparency, intro),
                CurrentCamera = camera,
                Visible = modelStates.Visible,

                [Out("AbsoluteSize")] = viewportSize,

                [Children] = {
                    scope:New "UIGradient" {
                        Rotation = 90,
                        Transparency = props.GradientTransparency
                    },
                    scope:New "WorldModel" {
                        [Children] = { modelStates.Model }
                    },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            Shadow = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HasShadow) ~= false then
                    local shadowModelStates = scope:ThrottledModel({
                        Model = props.Model,
                        CFrame = props.ModelOffset,
                        Accessory = props.Accessory,
                        Animation = props.Animation,
                        AnimationPriority = props.AnimationPriority,
                        AnimationSpeed = props.AnimationSpeed,
                        Animated = props.Animated,
                        OnModelCreated = onShadowModelCreated
                    })

                    return scope:New "ViewportFrame" {
                        Size = UDim2.new(1, 4, 1, 4),
                        Position = UDim2.new(0.5, 0, 0.5, -1),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageColor3 = Colors.Black,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 1,
                        ImageTransparency = scope:Lerp(1, shadowTransparency, intro),
                        CurrentCamera = camera,
                        Visible = shadowModelStates.Visible,
                        ZIndex = -1,

                        [Children] = {
                            scope:New "UIGradient" {
                                Rotation = 90,
                                Transparency = props.GradientTransparency
                            },
                            scope:New "WorldModel" {
                                [Children] = { shadowModelStates.Model }
                            },
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    }
                end
            end)
        }
    }))
    -- debug.profileend()
    return component
end
