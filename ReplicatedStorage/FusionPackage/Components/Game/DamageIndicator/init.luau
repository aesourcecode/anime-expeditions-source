local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

type Properties = {
    MaxIndicators: number?,
    PrewarmCount: number?,
    MaxDistance: number?,
    [any]: any
}

local DEFAULT_MAX_INDICATORS = 256
local DEFAULT_PREWARM_COUNT = 32
local DEFAULT_MAX_DISTANCE = 60
local MIN_LOGICAL_DEPTH = 0.1
-- ForgeVFX applies camera shake at Last + 1; use the final camera transform.
local RENDER_PRIORITY = Enum.RenderPriority.Last.Value + 10
local CANVAS_SIZE = Vector2.new(256, 64)
local FONT_SIZE = 32
local ICON_SIZE = 40
local ICON_GAP = 4
local TEXT_PADDING = 4
local MAX_ICON_LAYOUTS = 128
local CANVAS_PIXELS_PER_STUD = 256
local SCREEN_MARGIN = 128
local CURVE_STEPS = 128
local MIN_SCALE = 0.15
local DEFAULT_START_SCALE = 1.6
local random = Random.new()
local defaultColor = Color3.fromRGB(234, 50, 54)
local empty = table.freeze({})

local defaultParams = table.freeze({
    Velocity = Vector3.new(0, 6, 0),
    Accel = Vector3.new(0, -16, 0),
    Life = 0.70,
    TextBaseSize = 32,
    TextStartScale = DEFAULT_START_SCALE,
    RotateMaxDeg = 12,
    Wobble = 0.6,
    LateralKick = 1.5,
    VerticalKick = 2,
    InitialDeviceScale = 1
})

local function pick(params, key)
    local value = params[key]
    return if value == nil then defaultParams[key] else value
end

-- The text stays unchanged for its entire lifetime. Moving the part along the camera ray
-- changes apparent size without resizing the GUI's cached canvas.
local popCurve = table.create(CURVE_STEPS + 1)
local exitCurve = table.create(CURVE_STEPS + 1)
local defaultCurve = table.create(CURVE_STEPS + 1)
for index = 0, CURVE_STEPS do
    local progress = index / CURVE_STEPS
    local pop = math.max(0, 1 - progress / 0.18)
    local tail = math.max(0, (progress - 0.78) / 0.22)
    local inverseExit = 1 / math.max(MIN_SCALE, 1 - tail * tail)
    popCurve[index + 1] = pop * pop
    exitCurve[index + 1] = inverseExit
    defaultCurve[index + 1] = inverseExit / (1 + (DEFAULT_START_SCALE - 1) * pop * pop)
end
table.freeze(popCurve)
table.freeze(exitCurve)
table.freeze(defaultCurve)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local maxIndicators = math.max(0, math.floor(props.MaxIndicators or DEFAULT_MAX_INDICATORS))
    local prewarmCount = math.clamp(math.floor(props.PrewarmCount or DEFAULT_PREWARM_COUNT), 0, maxIndicators)
    local maxDistance = math.max(0, props.MaxDistance or DEFAULT_MAX_DISTANCE)
    local maxDistanceSquared = if maxDistance == 0 then math.huge else maxDistance * maxDistance
    local deviceScale = scope:DeviceScale()
    local renderStepName = "DamageIndicator_" .. HttpService:GenerateGUID(false)
    local active = table.create(maxIndicators)
    local parts = table.create(maxIndicators)
    local frames = table.create(maxIndicators)
    local pool = table.create(maxIndicators)
    local activeCount, poolCount = 0, 0
    local createdCount = 0
    local isRenderBound = false
    local destroyed = false
    local iconLayouts = {}
    local iconLayoutCount = 0
    -- Live entries spawned with a merge key; a new indicator with the same key updates
    -- that entry's text.
    local keyed = {}

    -- Client-local adornees stay in the DataModel without entering world physics/spatial
    -- indexing.
    local folder = scope:New "Folder" {
        Name = "DamageIndicatorParts",
        Parent = ReplicatedStorage
    }
    local guiFolder = scope:New "ScreenGui" {
        Name = "DamageIndicatorRenderer",
        ResetOnSpawn = false,
        Parent = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else CoreGui
    }

    local template = scope:New "Part" {
        Name = "DamageNumber",
        Anchored = true,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        CastShadow = false,
        Transparency = 1,
        Size = Vector3.new(1, 0.25, 0.01),

        [Children] = {
            scope:New "SurfaceGui" {
                Name = "Canvas",
                ResetOnSpawn = false,
                Face = Enum.NormalId.Back,
                SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
                CanvasSize = CANVAS_SIZE,
                AlwaysOnTop = true,
                -- Above every health/status canvas (ZOffset = 0), including shrink-out.
                ZOffset = 1,
                LightInfluence = 0,
                Brightness = 1,
                Active = false,
                Enabled = false,
                ClipsDescendants = false,
                -- Proxy parts move farther away during shrink-out. Cull logical positions
                -- ourselves.
                MaxDistance = 0,

                [Children] = {
                    scope:New "TextLabel" {
                        Name = "Text",
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        FontFace = Font.fromName("FredokaOne"),
                        TextSize = FONT_SIZE,
                        TextColor3 = defaultColor,
                        Text = "",
                        TextWrapped = false,
                        TextScaled = false,
                        RichText = false,
                        AutoLocalize = false,

                        [Children] = {
                            scope:New "UIStroke" {
                                Color = Colors.Black,
                                Thickness = 3
                            },
                            scope:New "UIGradient" {
                                Enabled = false,
                                Rotation = 90
                            }
                        }
                    }
                }
            }
        }
    }

    -- Only status entries clone this decoration; damage-only entries keep their original
    -- UI.
    local iconTemplate = scope:New "ImageLabel" {
        Name = "Icon",
        Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        ImageColor3 = Colors.White,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,

        [Children] = scope:New "UIGradient" {
            Rotation = 90,
            Enabled = false
        }
    }

    local function getIconLayout(text: string)
        local layout = iconLayouts[text]
        if layout then
            return layout
        end

        local textBounds =
            TextService:GetTextSize(text, FONT_SIZE, Enum.Font.FredokaOne, Vector2.new(100000, CANVAS_SIZE.Y))
        local textWidth = math.ceil(textBounds.X)
        local contentWidth = ICON_SIZE + ICON_GAP + textWidth + TEXT_PADDING * 2
        local canvasWidth = CANVAS_SIZE.X
        while canvasWidth < contentWidth + TEXT_PADDING * 2 do
            canvasWidth *= 2
        end
        local left = (canvasWidth - contentWidth) * 0.5
        layout = {
            CanvasSize = Vector2.new(canvasWidth, CANVAS_SIZE.Y),
            PartSize = Vector3.new(canvasWidth / CANVAS_PIXELS_PER_STUD, 0.25, 0.01),
            IconPosition = UDim2.new(0, left, 0.5, 0),
            TextPosition = UDim2.fromOffset(left + ICON_SIZE + ICON_GAP + TEXT_PADDING, 0),
            TextSize = UDim2.new(0, textWidth + TEXT_PADDING, 1, 0)
        }

        -- Effect names repeat, so measurement is shared and bounded.
        if iconLayoutCount >= MAX_ICON_LAYOUTS then
            table.clear(iconLayouts)
            iconLayoutCount = 0
        end
        iconLayouts[text] = layout
        iconLayoutCount += 1
        return layout
    end

    local function configureIcon(entry, icon: string?, text: string, gradient: ColorSequence?)
        if type(icon) == "string" and icon ~= "" then
            local image = entry.Icon
            if not image then
                image = iconTemplate:Clone()
                image.Parent = entry.Gui
                entry.Icon = image
                entry.IconGradient = image.UIGradient
            end

            local layout = getIconLayout(text)
            if entry.IconLayout ~= layout then
                -- Layout is set only at spawn; movement and scaling still use the backing
                -- part.
                entry.Gui.CanvasSize = layout.CanvasSize
                entry.Part.Size = layout.PartSize
                image.Position = layout.IconPosition
                entry.Label.Position = layout.TextPosition
                entry.Label.Size = layout.TextSize
                entry.Label.TextXAlignment = Enum.TextXAlignment.Left
                entry.IconLayout = layout
            end

            image.Image = icon
            entry.IconGradient.Enabled = gradient ~= nil
            if gradient then
                entry.IconGradient.Color = gradient
            end
            image.Visible = true
        elseif entry.IconLayout then
            -- A pooled status entry can become a plain damage number or buff.
            entry.Icon.Visible = false
            entry.Gui.CanvasSize = CANVAS_SIZE
            entry.Part.Size = Vector3.new(1, 0.25, 0.01)
            entry.Label.Position = UDim2.fromOffset(0, 0)
            entry.Label.Size = UDim2.fromScale(1, 1)
            entry.Label.TextXAlignment = Enum.TextXAlignment.Center
            entry.IconLayout = nil
        end
    end

    local function createEntry()
        local part = template:Clone()
        part.Parent = folder
        local gui = part.Canvas
        local label = gui.Text
        createdCount += 1
        -- Stable, unique priorities prevent coplanar indicators from fighting. Assigned
        -- once per pooled entry; all stay above health canvases at 0.
        gui.ZOffset = createdCount
        gui.Adornee = part
        gui.Parent = guiFolder
        return { Part = part, Gui = gui, Label = label, Gradient = label.UIGradient }
    end

    for index = 1, prewarmCount do
        pool[index] = createEntry()
    end
    poolCount = prewarmCount

    local function unbindRenderStep()
        if isRenderBound then
            RunService:UnbindFromRenderStep(renderStepName)
            isRenderBound = false
        end
    end

    local function releaseAt(index: number)
        local entry = active[index]
        active[index] = active[activeCount]
        parts[index] = parts[activeCount]
        frames[index] = frames[activeCount]
        active[activeCount] = nil
        parts[activeCount] = nil
        frames[activeCount] = nil
        activeCount -= 1
        entry.Gui.Enabled = false
        if entry.Key ~= nil then
            keyed[entry.Key] = nil
            entry.Key = nil
        end
        poolCount += 1
        pool[poolCount] = entry
    end

    local function onRenderStep()
        -- Camera-ray proxies must follow every rendered frame. Throttling this introduces
        -- amplified parallax because the proxy is close to the camera.
        debug.profilebegin("DamageIndicator.Update")
        local now = os.clock()
        local camera = workspace.CurrentCamera
        if not camera then
            while activeCount > 0 do
                releaseAt(activeCount)
            end
            unbindRenderStep()
            debug.profileend()
            return
        end
        local cameraFrame = camera.CFrame
        local cameraPosition = cameraFrame.Position
        local rotation = cameraFrame.Rotation
        local forward = cameraFrame.LookVector
        local scale = math.max(0.001, peek(deviceScale))
        local canvasDepth = camera.ViewportSize.Y
            * 0.5
            / (math.tan(math.rad(camera.FieldOfView) * 0.5) * CANVAS_PIXELS_PER_STUD * scale)
        local minProxyDepth = -camera.NearPlaneZ + 0.01
        local index = 1
        while index <= activeCount do
            local entry = active[index]
            local age = now - entry.StartTime
            if age >= entry.Life then
                releaseAt(index)
                continue
            end
            local position = entry.Origin + entry.Velocity * age + entry.HalfAcceleration * (age * age)
            local offset = position - cameraPosition
            local depth = offset:Dot(forward)
            if depth <= MIN_LOGICAL_DEPTH or offset:Dot(offset) > maxDistanceSquared then
                releaseAt(index)
                continue
            end
            local sample = math.clamp(age * entry.CurveRate, 0, CURVE_STEPS)
            local sampleIndex = math.min(math.floor(sample), CURVE_STEPS - 1) + 1
            local alpha = sample - (sampleIndex - 1)
            local curve = entry.Curve
            local a = if curve
                then curve[sampleIndex]
                else exitCurve[sampleIndex] / (1 + entry.PopAmount * popCurve[sampleIndex])
            local b = if curve
                then curve[sampleIndex + 1]
                else exitCurve[sampleIndex + 1] / (1 + entry.PopAmount * popCurve[sampleIndex + 1])
            local inverseScale = a + (b - a) * alpha
            -- Recompute from current logical depth to keep pixel size stable when the
            -- camera moves toward, away from, or around the damage position.
            local proxyDepth = math.max(minProxyDepth, canvasDepth * entry.InvPixelScale * inverseScale)
            local orientation = rotation
            if entry.Roll ~= 0 then
                -- Roll the backing part in camera space; the fixed text canvas stays
                -- unchanged.
                local remaining = 1 - sample / CURVE_STEPS
                local roll = entry.Roll * (1 - remaining * remaining * remaining)
                orientation *= CFrame.Angles(0, 0, roll)
            end
            frames[index] = orientation + (cameraPosition + offset * (proxyDepth / depth))
            index += 1
        end
        if activeCount > 0 then
            workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
        else
            unbindRenderStep()
        end
        debug.profileend()
    end

    scope:BindAction(
        "SendDamageIndicator",
        function(value: any, position: Vector3, damageInfo: {}?, params: any, key: any?)
            if destroyed then
                return
            end
            local live = if key ~= nil then keyed[key] else nil
            if live then
                -- Merged hit: the live number shows the new total and keeps its motion.
                live.Label.Text = ((damageInfo or empty).Prefix or "")
                    .. tostring(value)
                    .. ((damageInfo or empty).Suffix or "")
                return
            end
            if activeCount >= maxIndicators then
                return
            end
            local camera = workspace.CurrentCamera
            if not camera then
                return
            end
            local cameraFrame = camera.CFrame
            local offset = position - cameraFrame.Position
            if offset:Dot(offset) > maxDistanceSquared then
                return
            end
            local point = camera:WorldToViewportPoint(position)
            local viewport = camera.ViewportSize
            if point.Z <= MIN_LOGICAL_DEPTH or viewport.Y <= 0 then
                return
            end
            local scale = math.max(0.001, peek(deviceScale))
            local margin = SCREEN_MARGIN * scale
            if
                point.X < -margin
                or point.X > viewport.X + margin
                or point.Y < -margin
                or point.Y > viewport.Y + margin
            then
                return
            end

            debug.profilebegin("DamageIndicator.Spawn")
            params = params or empty
            damageInfo = damageInfo or empty
            local entry
            if poolCount > 0 then
                entry = pool[poolCount]
                pool[poolCount] = nil
                poolCount -= 1
            else
                entry = createEntry()
            end

            local wobble = pick(params, "Wobble")
            local lateral = random:NextNumber(-1, 1) * pick(params, "LateralKick")
            entry.Origin = position + cameraFrame.RightVector * random:NextNumber(-wobble, wobble)
            entry.Velocity = pick(params, "Velocity")
                + cameraFrame.RightVector * lateral
                + Vector3.new(0, random:NextNumber(0, math.max(0, pick(params, "VerticalKick"))), 0)
            entry.HalfAcceleration = pick(params, "Accel") * 0.5
            entry.StartTime = os.clock()
            entry.Life = math.max(0.001, pick(params, "Life"))
            entry.CurveRate = CURVE_STEPS / entry.Life
            local startScale = math.clamp(pick(params, "TextStartScale"), MIN_SCALE, 4)
            entry.Curve = if startScale == DEFAULT_START_SCALE
                then defaultCurve
                elseif startScale == 1 then exitCurve
                else nil
            entry.PopAmount = startScale - 1
            local maxRotation = math.rad(math.clamp(pick(params, "RotateMaxDeg"), 0, 45))
            entry.Roll = if maxRotation == 0 then 0 else random:NextNumber(-maxRotation, maxRotation)

            -- Keep the requested pixel size independent of camera distance. Font, canvas,
            -- and part sizes stay fixed, even for custom TextBaseSize values.
            local focalLength = viewport.Y * 0.5 / math.tan(math.rad(camera.FieldOfView) * 0.5)
            local textScale = math.clamp(pick(params, "TextBaseSize"), 1, 128) / FONT_SIZE
            local initialScale = math.clamp(pick(params, "InitialDeviceScale"), 0.01, 4)
            entry.InvPixelScale = 1 / (textScale * initialScale)
            local gradient = damageInfo.Gradient
            local text = (damageInfo.Prefix or "") .. tostring(value) .. (damageInfo.Suffix or "")
            entry.Label.Text = text
            entry.Label.TextColor3 = if gradient then Colors.White else defaultColor
            entry.Gradient.Enabled = gradient ~= nil
            if gradient then
                entry.Gradient.Color = gradient
            end
            if params.ShowIcon or entry.IconLayout then
                configureIcon(entry, if params.ShowIcon then damageInfo.Icon else nil, text, gradient)
            end

            local proxyDepth = math.max(
                -camera.NearPlaneZ + 0.01,
                focalLength * entry.InvPixelScale / (CANVAS_PIXELS_PER_STUD * scale * startScale)
            )
            local firstFrame = cameraFrame.Rotation
                + (cameraFrame.Position + (entry.Origin - cameraFrame.Position) * (proxyDepth / point.Z))
            entry.Part.CFrame = firstFrame
            entry.Gui.Enabled = true
            activeCount += 1
            active[activeCount] = entry
            parts[activeCount] = entry.Part
            frames[activeCount] = firstFrame
            if key ~= nil then
                entry.Key = key
                keyed[key] = entry
            end
            if not isRenderBound then
                RunService:BindToRenderStep(renderStepName, RENDER_PRIORITY, onRenderStep)
                isRenderBound = true
            end
            debug.profileend()
        end
    )

    -- Pop, shrink, and part rotation are evaluated every rendered frame. Legacy
    -- fade/plateau and update-rate overrides remain unused.
    table.insert(scope, function()
        destroyed = true
        unbindRenderStep()
        guiFolder:Destroy()
        folder:Destroy()
        table.clear(active)
        table.clear(parts)
        table.clear(frames)
        table.clear(pool)
        table.clear(iconLayouts)
        table.clear(keyed)
        activeCount, poolCount = 0, 0
    end)
end
