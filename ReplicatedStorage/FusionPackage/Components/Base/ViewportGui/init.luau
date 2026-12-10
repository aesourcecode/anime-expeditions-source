local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}
local ZERO_PADDING = UDim2.new()
local MAX_PART_SIZE = 2048

type Properties = {
    Transparency: Fusion.UsedAs<number>?,
    LightInfluence: Fusion.UsedAs<number>?,
    Brightness: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    ZOffset: Fusion.UsedAs<number>?,
    -- Extra render bounds per side; children keep their viewport-sized coordinate space.
    RenderPadding: Fusion.UsedAs<UDim2>?,
    ZIndexBehavior: Fusion.UsedAs<Enum.ZIndexBehavior>?,
    [any]: any
}

local function resolvePadding(padding: UDim2, viewportSize: Vector2): Vector2
    assert(typeof(padding) == "UDim2", "ViewportGui.RenderPadding must be a UDim2")
    local x = padding.X.Scale * viewportSize.X + padding.X.Offset
    local y = padding.Y.Scale * viewportSize.Y + padding.Y.Offset
    assert(
        x >= 0 and x < math.huge and y >= 0 and y < math.huge,
        "ViewportGui.RenderPadding must resolve to finite, non-negative pixel amounts"
    )
    return Vector2.new(math.ceil(x), math.ceil(y))
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local camera = workspace.CurrentCamera
    local viewportSize = scope:FullViewportSize()
    local fieldOfView = scope:PropertyOf(camera, "FieldOfView")
    local distance = props.Distance or 1
    local hasRenderPadding = props.RenderPadding ~= nil

    local part = scope:New "Part" {
        Name = "ViewportGui",
        Anchored = true,
        CanCollide = false,
        CanQuery = false,
        CanTouch = false,
        Transparency = props.Transparency or 1,
        Color = Colors.Black,
        Material = Enum.Material.Neon,
        CastShadow = false,
        Parent = workspace.CurrentCamera
    }
    local surfaceGui = scope:New "SurfaceGui" {
        Adornee = part,
        Face = Enum.NormalId.Back,
        CanvasSize = if hasRenderPadding then peek(viewportSize) or Vector2.one else viewportSize,
        ZIndexBehavior = props.ZIndexBehavior or Enum.ZIndexBehavior.Global,
        LightInfluence = props.LightInfluence or 0,
        Brightness = props.Brightness,
        ZOffset = props.ZOffset,
        Parent = part,

        [Children] = if hasRenderPadding then nil else props[Children]
    }

    -- Bind to Render Step Opt-in only. Unpadded callers keep the original hierarchy and
    -- behavior.
    local content = nil
    if hasRenderPadding then
        content = scope:New "Frame" {
            Name = "ViewportContent",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = false,
            Parent = surfaceGui,

            [Children] = props[Children]
        }
    end

    local id = HttpService:GenerateGUID()
    local warnedPaddingLimit = false
    local function update()
        local viewportSize = peek(viewportSize) or Vector2.one
        if viewportSize.X <= 0 or viewportSize.Y <= 0 then
            return
        end
        local distance = peek(distance)
        local fieldOfView = camera.FieldOfView
        local fovRad = math.rad(fieldOfView)
        local halfHeight = distance * math.tan(fovRad / 2)
        local halfWidth = halfHeight * (viewportSize.X / viewportSize.Y)
        local canvasSize = viewportSize

        if content then
            local padding = resolvePadding(peek(props.RenderPadding) or ZERO_PADDING, viewportSize)
            -- Do not let the engine clamp a huge Part and stretch the visible UI.
            local pixelsPerStud = viewportSize.X / (2 * halfWidth)
            local maxCanvasSize = math.floor(MAX_PART_SIZE * pixelsPerStud)
            local maxPaddingX = math.max(0, math.floor((maxCanvasSize - viewportSize.X) / 2))
            local maxPaddingY = math.max(0, math.floor((maxCanvasSize - viewportSize.Y) / 2))
            local paddingX = math.min(padding.X, maxPaddingX)
            local paddingY = math.min(padding.Y, maxPaddingY)
            if (paddingX < padding.X or paddingY < padding.Y) and not warnedPaddingLimit then
                warn(
                    "ViewportGui.RenderPadding was limited by the maximum Part size; visible content size is preserved"
                )
                warnedPaddingLimit = true
            end

            canvasSize = viewportSize + Vector2.new(2 * paddingX, 2 * paddingY)
            if surfaceGui.CanvasSize ~= canvasSize then
                surfaceGui.CanvasSize = canvasSize
            end
            local contentSize = UDim2.fromOffset(viewportSize.X, viewportSize.Y)
            if content.Size ~= contentSize then
                content.Size = contentSize
            end
        end

        part.CFrame = camera.CFrame * CFrame.new(0, 0, -distance)
        part.Size = Vector3.new(
            2 * halfWidth * (canvasSize.X / viewportSize.X),
            2 * halfHeight * (canvasSize.Y / viewportSize.Y),
            0.1
        )
        surfaceGui.PixelsPerStud = canvasSize.X / part.Size.X
    end
    RunService:BindToRenderStep(id, Enum.RenderPriority.Camera.Value + 50, update)
    update()
    table.insert(scope, function()
        RunService:UnbindFromRenderStep(id)
    end)

    return surfaceGui
end
