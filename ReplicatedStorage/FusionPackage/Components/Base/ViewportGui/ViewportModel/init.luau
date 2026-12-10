local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local ThrottledModel = require(Package.Components.Base.ThrottledModel)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Sizeless = require(Package.Components.Base.Sizeless),
    ThrottledModel = require(Package.Components.Base.ThrottledModel),
    ViewportCFrame = require(Package.Components.Base.ViewportGui.ViewportCFrame),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    PlayerProcessor = require(Package.Components.Processors.Player)
}

export type Properties = StyledBlock.Properties & ThrottledModel.Properties & {
    ModelOutput: Fusion.Value<Model?>?,
    Offset: Fusion.UsedAs<CFrame>?,
    Scale: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    ViewportOffset: Fusion.UsedAs<CFrame>?,
    CameraOffset: Fusion.UsedAs<CFrame>?,
    CameraFOV: Fusion.UsedAs<number>?,
    CameraOffsetIsCameraCFrame: Fusion.UsedAs<boolean>?,
    ReverseCameraFacing: Fusion.UsedAs<boolean>?,
    LightColor: Fusion.UsedAs<Color3>?,
    LightDirection: Fusion.UsedAs<Vector3>?,
    LightBrightness: Fusion.UsedAs<number>?,
    FillColor: Fusion.UsedAs<Color3>?,
    FillTransparency: Fusion.UsedAs<number>?,
    OutlineColor: Fusion.UsedAs<Color3>?,
    OutlineTransparency: Fusion.UsedAs<number>?,
    DepthMode: Enum.HighlightDepthMode?,
    DisableEffects: Fusion.UsedAs<boolean>?,
    Anchored: boolean?,
    Parent: Instance?,
    OnModelCreated: ((scope: Fusion.Scope, model: Model) -> Fusion.Child)?,
    [any]: any
}

local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    LightBrightness = 0.3,
    ReverseCameraFacing = false,
    Animated = true
}

local function scaleCFramePosition(offset: CFrame, scale: number): CFrame
    return CFrame.new(offset.Position * scale) * offset.Rotation
end

-- Track GUI visibility through events so hidden world previews stop animating.
local function observeVisibility(scope, component, output)
    local connections = {}

    local function disconnect()
        for _, connection in connections do
            connection:Disconnect()
        end
        table.clear(connections)
    end

    local function update()
        local current = peek(component)
        local visible = current ~= nil and current:IsDescendantOf(game)
        while current and visible do
            if current:IsA("GuiObject") then
                visible = current.Visible
            elseif current:IsA("LayerCollector") then
                visible = current.Enabled
            end
            current = current.Parent
        end
        if peek(output) ~= visible then
            output:set(visible)
        end
    end

    local function bind()
        disconnect()
        local root = peek(component)
        local current = root
        while current do
            local property = if current:IsA("GuiObject")
                then "Visible"
                elseif current:IsA("LayerCollector") then "Enabled"
                else nil
            if property then
                table.insert(connections, current:GetPropertyChangedSignal(property):Connect(update))
            end
            current = current.Parent
        end
        if root then
            table.insert(connections, root.AncestryChanged:Connect(bind))
        end
        update()
    end

    scope:Observer(component):onBind(bind)
    table.insert(scope, disconnect)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local component = scope:Value()
    local absolutePosition = scope:Value()
    local hasHighlight = scope:Or(scope:IsValid(props.FillColor), scope:IsValid(props.OutlineColor))

    local isVisible = scope:Value(false)
    local animationSpeed = scope:Computed(function(use)
        return if use(isVisible) then use(props.AnimationSpeed) or 1 else 0
    end)
    observeVisibility(scope, component, isVisible)

    local scaledViewportOffset = scope:Computed(function(use)
        local rawOffset = CFrame.identity
        if props.ViewportOffset ~= nil then
            rawOffset = use(props.ViewportOffset) or CFrame.identity
        end

        local scale = 1
        if props.Scale ~= nil then
            scale = use(props.Scale) or 1
        end

        return scaleCFramePosition(rawOffset, scale)
    end)

    local scaledCameraOffset = scope:Computed(function(use)
        local scale = use(props.Scale) or 1
        local cameraOffset = CFrame.identity

        if props.CameraOffset ~= nil then
            cameraOffset = use(props.CameraOffset) or CFrame.identity
        end

        return scaleCFramePosition(cameraOffset, scale)
    end)

    local viewportCFrame = scope:ViewportCFrame({
        Position = absolutePosition,
        Offset = props.Offset,
        ViewportOffset = scaledViewportOffset,
        CameraOffset = scaledCameraOffset,
        CameraOffsetIsCameraCFrame = props.CameraOffsetIsCameraCFrame,
        ReverseCameraFacing = props.ReverseCameraFacing,
        CameraFOV = props.CameraFOV,
        Distance = props.Distance
    })

    -- Model
    local modelStates = scope:ThrottledModel({
        Model = props.Model,
        Accessory = props.Accessory,
        Animation = props.Animation,
        AnimationPriority = props.AnimationPriority,
        AnimationSpeed = animationSpeed,
        AnimationTimePosition = props.AnimationTimePosition,
        AnimationOutput = props.AnimationOutput,
        Scale = props.Scale,
        CFrame = viewportCFrame,
        Anchored = props.Anchored,
        Animated = props.Animated,

        OnModelCreated = function(scope: Fusion.Scope, model: Model)
            local toggledVFX

            local function disableEffects()
                local isEnabled = not peek(props.DisableEffects)
                toggledVFX = Actions.ToggleAssetAura(model, isEnabled, toggledVFX)
            end
            scope:Observer(props.DisableEffects):onBind(disableEffects)

            local function updateParent()
                local visible = peek(isVisible)
                local parent = peek(props.Parent) or workspace.CurrentCamera

                if visible then
                    model.Parent = parent
                else
                    model.Parent = nil
                end
            end
            -- Keep parenting here so model creation cannot reattach a hidden preview.
            scope:Observer(isVisible):onBind(updateParent)

            if props.ModelOutput then
                props.ModelOutput:set(model)
            end

            if props.OnModelCreated then
                props.OnModelCreated(scope, model)
            end
        end
    })

    -- Lighting
    scope:New "Attachment" {
        CFrame = scope:Computed(function(use, scope: typeof(scope))
            local cframe = use(viewportCFrame) or CFrame.identity
            local lightDirection = use(props.LightDirection) or Vector3.new(0, 1, -6)
            return cframe * CFrame.new(lightDirection)
        end),
        Parent = workspace.Terrain,

        [Children] = scope:New "PointLight" {
            Color = props.LightColor,
            Brightness = props.LightBrightness,
            Range = 10
        }
    }

    -- Highlight
    scope:Observer(scope:Computed(function(use, scope: typeof(scope))
        if use(hasHighlight) and use(modelStates.Visible) then
            return scope:New "Highlight" {
                FillColor = props.FillColor,
                FillTransparency = props.FillTransparency or 1,
                OutlineColor = props.OutlineColor,
                OutlineTransparency = props.OutlineTransparency or 1,
                DepthMode = props.DepthMode or Enum.HighlightDepthMode.Occluded,
                Parent = modelStates.Model
            }
        end
    end))

    return component:set(scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "Frame" {
                Size = UDim2.new(),
                [Out("AbsolutePosition")] = absolutePosition
            }
        }
    })))
end
