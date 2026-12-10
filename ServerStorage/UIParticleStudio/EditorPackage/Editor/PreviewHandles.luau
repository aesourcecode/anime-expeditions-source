--[[

PreviewHandles

Owns the particle preview's direct-manipulation handles, canvas layout, footer number
fields and tooltips. Each drag writes through the app's current model, so a replaced model
receives the edit, and zero-displacement moves never write.

--]]

const S = require("./Schema")
const W = require("./Widgets")

const C = W.Colors
const TOOLTIPS: { [string]: { Help: string, Name: string } } = {
    CanvasPresets = {
        Help = "Choose a square, landscape or portrait canvas, or save the current dimensions as a named preset. Presets are shared across projects; the chosen size belongs to the current project.",
        Name = "Canvas size presets"
    },
    Grid = {
        Help = "Scale shows each grid interval as a fraction of the canvas width or height. The zero axes cross at canvas center: +0.1 from the center corresponds to an Origin scale of 0.6 when its offset is zero. Intervals adapt to zoom, using values such as 0.05, 0.1, 0.2 and 0.25. Options > Grid units also offers Square pixels. Drag snap steps remain controlled separately in Options.",
        Name = "Grid spacing"
    },
    Loop = {
        Help = "Repeat the whole preview at its fixed duration when continuous or held layers are present. Finite-only effects replay after draining. Turn off to pause at the end. The highlighted icon means looping is on; exported playback is unchanged.",
        Name = "Loop preview"
    },
    Origin = {
        Help = "Drag to move the emitter. Options > Origin drag units selects Scale or Offset components; the corresponding snap step applies. Hold Shift for larger steps. The other UDim2 components stay fixed, and the grid's zero axes stay anchored to the canvas center.",
        Name = "Origin"
    },
    Rotation = {
        Help = "Drag around Origin to set the particle's starting angle. Snaps to 1 degree by default; hold Shift for 15-degree increments. Both steps are configurable in Options. Preserves a random range's width. Spin, RotationOverLife and motion alignment still add to this angle. Visible while the Rotation section is open.",
        Name = "Rotation"
    },
    Target = {
        Help = "Drag to set one destination for every particle. The small marker at the connector's end is the exact point. Position is relative to Origin in the selected Space; (0, 0) returns particles to Origin. Uses the matching Scale or Offset snap step. Target.Progress controls when particles arrive.",
        Name = "Target"
    }
}

export type CanvasSettings = {
    read Height: number,
    read Width: number
}

export type Coordinates = {
    CanvasPoint: (Vector2) -> Vector2,
    LayerBounds: () -> (Vector2, Vector2),
    LayerDimensions: () -> Vector2,
    VectorReadout: (string, Vector2, string?, string?) -> (string, string)
}

export type FieldContext = {
    BottomBoxes: { [string]: TextBox },
    LayoutFooter: () -> (() -> ...unknown)?,
    Limits: { [string]: { [number]: number | boolean } },
    ValueText: (string) -> string
}

export type FieldPreview<Self> = {
    read Layout: () -> ...unknown,
    Playing: boolean,
    read Seek: (Self, number) -> ...unknown,
    read SetCanvasDimension: (Self, string, number) -> ...unknown,
    read Settings: { [string]: number | string | boolean | Color3 }
}

export type LayoutPreview = {
    read RefreshZoom: (() -> ...unknown)?,
    read Settings: CanvasSettings & {
        read PanX: number,
        read PanY: number,
        read Zoom: number
    },
    read UpdateGuides: () -> ...unknown
}

export type SpreadHandle = { Gui: GuiObject, X: number, Y: number }

const PreviewHandles = {}

PreviewHandles.Tooltips = TOOLTIPS

-- Binds one of the preview's fixed tooltips to its control.
function PreviewHandles.tooltip(scope: W.Scope, app, gui: GuiObject, key: string)
    const tooltip = assert(TOOLTIPS[key], `Unknown preview tooltip "{key}".`)
    app:BindTooltip(scope, gui, tooltip.Name, tooltip.Help)
end

-- Maps pointer positions into the selected layer's design space. A locked layer canvas is
-- fitted inside the preview canvas, so its own dimensions stay authoritative.
function PreviewHandles.coordinates(app, preview: { read Settings: CanvasSettings }, canvas: GuiObject): Coordinates
    local function layerDimensions(): Vector2
        return app.Model.Config.CanvasSize or Vector2.new(preview.Settings.Width, preview.Settings.Height)
    end
    local function layerBounds(): (Vector2, Vector2)
        local dimensions = layerDimensions()
        local fit = if app.Model.Config.CanvasSize
            then math.min(preview.Settings.Width / dimensions.X, preview.Settings.Height / dimensions.Y)
            else 1
        local size = dimensions
            / Vector2.new(preview.Settings.Width, preview.Settings.Height)
            * fit
            * canvas.AbsoluteSize
        return canvas.AbsolutePosition + (canvas.AbsoluteSize - size) * 0.5, size
    end
    local function canvasPoint(p: Vector2): Vector2
        local position, size = layerBounds()
        return (p - position) / Vector2.new(math.max(size.X, 0.001), math.max(size.Y, 0.001)) * layerDimensions()
    end
    local function vectorReadout(name: string, value: Vector2, xLabel: string?, yLabel: string?): (string, string)
        local scaled = (app.Model.Config.Space or "Offset") == "Scale"
        local step = if scaled then W.DragStep(app, "ScaleSnap") else W.DragStep(app, "OffsetSnap")
        return name .. (if scaled then " (Scale)" else " (px)"),
            (xLabel or "X")
                .. ": "
                .. W.ReadoutNumber(value.X, step)
                .. "   "
                .. (yLabel or "Y")
                .. ": "
                .. W.ReadoutNumber(value.Y, step)
    end
    return {
        CanvasPoint = canvasPoint,
        LayerBounds = layerBounds,
        LayerDimensions = layerDimensions,
        VectorReadout = vectorReadout
    }
end

function PreviewHandles.bindOrigin(
    scope: W.Scope,
    app,
    preview: { read Settings: { read OriginUnits: string } },
    origin: GuiObject,
    coordinates: Coordinates
)
    local canvasPoint, layerDimensions = coordinates.CanvasPoint, coordinates.LayerDimensions
    local originStart: Vector2, originInitial: UDim2 = Vector2.zero, S.Get(app.Model.Config, "Origin")
    W.Drag(scope, origin, app, function(p: Vector2)
        local delta = canvasPoint(p) - originStart
        if delta == Vector2.zero then
            return
        end
        local o = originInitial
        if preview.Settings.OriginUnits == "Scale" then
            local x = if delta.X == 0
                then o.X.Scale
                else W.SnapNumber(o.X.Scale + delta.X / layerDimensions().X, W.DragStep(app, "ScaleSnap"))
            local y = if delta.Y == 0
                then o.Y.Scale
                else W.SnapNumber(o.Y.Scale + delta.Y / layerDimensions().Y, W.DragStep(app, "ScaleSnap"))
            app.Model:Set("Origin", UDim2.new(x, o.X.Offset, y, o.Y.Offset))
        else
            local step = W.PixelSnapStep(W.DragStep(app, "OffsetSnap"))
            local x = if delta.X == 0 then o.X.Offset else W.SnapNumber(o.X.Offset + delta.X, step)
            local y = if delta.Y == 0 then o.Y.Offset else W.SnapNumber(o.Y.Offset + delta.Y, step)
            app.Model:Set("Origin", UDim2.new(o.X.Scale, x, o.Y.Scale, y))
        end
    end, function(p: Vector2)
        originInitial = S.Get(app.Model.Config, "Origin")
        originStart = canvasPoint(p)
    end, function()
        local o: UDim2 = S.Get(app.Model.Config, "Origin")
        local x, y = o.X.Scale * layerDimensions().X + o.X.Offset, o.Y.Scale * layerDimensions().Y + o.Y.Offset
        local scaled = preview.Settings.OriginUnits == "Scale"
        local step = if scaled then W.DragStep(app, "ScaleSnap") else W.PixelSnapStep(W.DragStep(app, "OffsetSnap"))
        return "Origin (" .. preview.Settings.OriginUnits .. ")",
            "X: " .. W.ReadoutNumber(if scaled then o.X.Scale else o.X.Offset, step) .. "   Y: " .. W.ReadoutNumber(
                if scaled then o.Y.Scale else o.Y.Offset,
                step
            ) .. "\nLayer px: (" .. W.ReadoutNumber(x) .. ", " .. W.ReadoutNumber(y) .. ")" .. "\nUDim2: (" .. W.ReadoutNumber(
                o.X.Scale,
                W.DragStep(app, "ScaleSnap")
            ) .. ", " .. W.ReadoutNumber(o.X.Offset) .. ", " .. W.ReadoutNumber(
                o.Y.Scale,
                W.DragStep(app, "ScaleSnap")
            ) .. ", " .. W.ReadoutNumber(o.Y.Offset) .. ")"
    end)
    PreviewHandles.tooltip(scope, app, origin, "Origin")
end

function PreviewHandles.bindTarget(scope: W.Scope, app, targetHandle: GuiObject, coordinates: Coordinates)
    local canvasPoint, layerDimensions = coordinates.CanvasPoint, coordinates.LayerDimensions
    local targetStart: Vector2, targetInitial: Vector2 = Vector2.zero, Vector2.zero
    W.Drag(scope, targetHandle, app, function(p: Vector2)
        if not app.Model.Config.Target then
            return
        end
        local delta = canvasPoint(p) - targetStart
        if delta == Vector2.zero then
            return
        end
        local scaled = (app.Model.Config.Space or "Offset") == "Scale"
        if scaled then
            delta /= layerDimensions()
        end
        local step = if scaled then W.DragStep(app, "ScaleSnap") else W.DragStep(app, "OffsetSnap")
        app.Model:Set(
            "Target.Position",
            Vector2.new(
                if delta.X == 0 then targetInitial.X else W.SnapNumber(targetInitial.X + delta.X, step),
                if delta.Y == 0 then targetInitial.Y else W.SnapNumber(targetInitial.Y + delta.Y, step)
            )
        )
    end, function(p: Vector2)
        targetInitial = S.Get(app.Model.Config, "Target.Position")
        targetStart = canvasPoint(p)
    end, function()
        return coordinates.VectorReadout("Target / from Origin", S.Get(app.Model.Config, "Target.Position"))
    end)
    PreviewHandles.tooltip(scope, app, targetHandle, "Target")
end

-- Creates the eight spread resize handles. Edges change one dimension and corners both,
-- keeping the spawn shape centered on Origin.
function PreviewHandles.spreadHandles(
    scope: W.Scope,
    app,
    guides: GuiObject,
    coordinates: Coordinates
): { SpreadHandle }
    local canvasPoint, layerDimensions = coordinates.CanvasPoint, coordinates.LayerDimensions
    local spreadHandles: { SpreadHandle } = {}
    for _, d in
        {
            { "Left", -1, 0 },
            { "Right", 1, 0 },
            { "Top", 0, -1 },
            { "Bottom", 0, 1 },
            { "TopLeft", -1, -1 },
            { "TopRight", 1, -1 },
            { "BottomLeft", -1, 1 },
            { "BottomRight", 1, 1 }
        }
    do
        local handle: TextButton = W.Button(scope, guides, "", function() end, {
            Name = "Spread" .. d[1],
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
            BackgroundColor3 = C.Blue,
            ZIndex = guides.ZIndex + 8
        })
        spreadHandles[#spreadHandles + 1] = { Gui = handle, X = d[2] :: number, Y = d[3] :: number }
        local initial: Vector2, start: Vector2 = Vector2.zero, Vector2.zero
        W.Drag(scope, handle, app, function(p: Vector2)
            local delta = canvasPoint(p) - start
            if delta == Vector2.zero then
                return
            end
            local scaled = (app.Model.Config.Space or "Offset") == "Scale"
            if scaled then
                delta /= layerDimensions()
            end
            local step = if scaled then W.DragStep(app, "ScaleSnap") else W.DragStep(app, "OffsetSnap")
            local x = if (d[2] :: number) == 0 or delta.X == 0
                then initial.X
                else W.SnapNumber(initial.X + 2 * (d[2] :: number) * delta.X, step, 0)
            local y = if (d[3] :: number) == 0 or delta.Y == 0
                then initial.Y
                else W.SnapNumber(initial.Y + 2 * (d[3] :: number) * delta.Y, step, 0)
            app.Model:Set("Spread", Vector2.new(x, y))
        end, function(p: Vector2)
            initial = S.Get(app.Model.Config, "Spread")
            start = canvasPoint(p)
        end, function()
            return coordinates.VectorReadout("Spread", S.Get(app.Model.Config, "Spread"), "Width", "Height")
        end)
        app:BindTooltip(
            scope,
            handle,
            "Resize spread",
            "Drag an edge to change one dimension or a corner to change both. The spawn shape stays centered on Origin. Spread stores its full width and height in the selected Space."
        )
    end
    return spreadHandles
end

-- Rotates around the origin handle's center, preserving a random range's width.
function PreviewHandles.bindRotation(scope: W.Scope, app, rotationHandle: GuiObject, origin: GuiObject)
    local rotateInitial: number | NumberRange, rotateCenter: Vector2, rotateLast: number, rotateDelta: number =
        0, Vector2.zero, 0, 0
    local function pointerAngle(p: Vector2): number
        local d = p - rotateCenter
        return math.deg(math.atan2(d.Y, d.X))
    end
    W.Drag(scope, rotationHandle, app, function(p: Vector2)
        if (p - rotateCenter).Magnitude < 4 then
            return
        end
        local angle = pointerAngle(p)
        rotateDelta += (angle - rotateLast + 180) % 360 - 180
        rotateLast = angle
        local initial: number = if typeof(rotateInitial) == "NumberRange"
            then (rotateInitial.Min + rotateInitial.Max) * 0.5
            else rotateInitial
        local center = W.SnapNumber(initial + rotateDelta, W.DragStep(app, "RotationSnap"))
        if typeof(rotateInitial) == "NumberRange" then
            local delta = center - initial
            app.Model:Set("Rotation", NumberRange.new(rotateInitial.Min + delta, rotateInitial.Max + delta))
        else
            app.Model:Set("Rotation", center)
        end
    end, function(p: Vector2)
        rotateInitial = S.Get(app.Model.Config, "Rotation")
        rotateDelta = 0
        rotateCenter = origin.AbsolutePosition + origin.AbsoluteSize * 0.5
        rotateLast = pointerAngle(p)
    end, function()
        local value = S.Get(app.Model.Config, "Rotation")
        local step = W.DragStep(app, "RotationSnap")
        return "Rotation",
            if typeof(value) == "NumberRange"
                then W.ReadoutNumber(value.Min, step) .. " to " .. W.ReadoutNumber(value.Max, step) .. " deg"
                else W.ReadoutNumber(value, step) .. " deg"
    end)
    PreviewHandles.tooltip(scope, app, rotationHandle, "Rotation")
end

-- Binds one path point handle. Edits replace the whole Path.Points array with a clone, so
-- the previous array is never mutated.
function PreviewHandles.bindPathPoint(scope: W.Scope, app, point: GuiObject, index: number, coordinates: Coordinates)
    local canvasPoint, layerDimensions = coordinates.CanvasPoint, coordinates.LayerDimensions
    local initial, start = Vector2.zero, Vector2.zero
    W.Drag(scope, point, app, function(p: Vector2)
        local delta = canvasPoint(p) - start
        if delta == Vector2.zero then
            return
        end
        local scaled = (app.Model.Config.Space or "Offset") == "Scale"
        if scaled then
            delta /= layerDimensions()
        end
        local step = if scaled then W.DragStep(app, "ScaleSnap") else W.DragStep(app, "OffsetSnap")
        local location = Vector2.new(
            if delta.X == 0 then initial.X else W.SnapNumber(initial.X + delta.X, step),
            if delta.Y == 0 then initial.Y else W.SnapNumber(initial.Y + delta.Y, step)
        )
        local list = S.Clone(app.Model.Config.Path.Points)
        list[index] = location
        app.Model:Set("Path.Points", list)
    end, function(p: Vector2)
        initial = app.Model.Config.Path.Points[index]
        start = canvasPoint(p)
    end, function()
        return coordinates.VectorReadout(
            "Path point " .. index .. " / from Origin",
            app.Model.Config.Path.Points[index]
        )
    end)
end

-- Fits the canvas inside its viewport at the current zoom and pan, then refreshes guides
-- and the optional zoom readout.
function PreviewHandles.layout(preview: LayoutPreview, app, canvas: GuiObject, holder: GuiObject, uiScale: UIScale)
    canvas.Size = UDim2.fromOffset(preview.Settings.Width, preview.Settings.Height)
    canvas.Position = UDim2.new(0.5, preview.Settings.PanX, 0.5, preview.Settings.PanY)
    local available = holder.AbsoluteSize / math.max(app:Scale(), 0.001)
    local fit = math.max(
        0.02,
        math.min((available.X - 36) / preview.Settings.Width, (available.Y - 36) / preview.Settings.Height)
    )
    uiScale.Scale = fit * preview.Settings.Zoom
    preview.UpdateGuides()
    if preview.RefreshZoom then
        preview.RefreshZoom()
    end
end

-- Creates one footer number field. The clock changes ten times a second, so only typed
-- clock edits relayout the footer; playback reserves a width for the whole time range.
function PreviewHandles.field<Self>(
    scope: W.Scope,
    app,
    preview: Self & FieldPreview<Self>,
    parent: GuiObject,
    key: string,
    help: string,
    unit: string?,
    context: FieldContext
): TextBox
    local box: TextBox
    box = W.Box(scope, parent, context.ValueText(key), function(text)
        app:Try(function()
            local n = tonumber(text)
            assert(type(n) == "number" and S.Finite(n), "Enter a finite number")
            if key == "Time" then
                assert(n >= 0, "Time must be nonnegative")
                preview.Playing = false
                preview:Seek(n)
            else
                local limit = context.Limits[key]
                assert(
                    n >= (limit[1] :: number) and n <= (limit[2] :: number) and (not limit[3] or n % 1 == 0),
                    "Value is outside the allowed range"
                )
                if key == "Width" or key == "Height" then
                    preview:SetCanvasDimension(key, n)
                elseif key == "Duration" then
                    app.Model:SetPreview("PreviewDuration", n)
                else
                    preview.Settings[key] = n
                    preview.Layout()
                end
            end
            app:Touch()
        end)
        box.Text = context.ValueText(key)
        local layoutFooter = context.LayoutFooter()
        if layoutFooter then
            layoutFooter()
        end
    end, {
        Name = "Bottom" .. key,
        Size = UDim2.fromOffset(52, 30),
        TextXAlignment = Enum.TextXAlignment.Right,
        Unit = unit
    })
    context.BottomBoxes[key] = box
    app:BindTooltip(scope, box, key, help)
    scope[#scope + 1] = box:GetPropertyChangedSignal("Text"):Connect(function()
        local layoutFooter = context.LayoutFooter()
        if layoutFooter and (key ~= "Time" or box:IsFocused()) then
            layoutFooter()
        end
    end)
    return box
end

return PreviewHandles
