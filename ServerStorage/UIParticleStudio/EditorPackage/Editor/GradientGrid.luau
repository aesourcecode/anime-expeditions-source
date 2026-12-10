-- Recycle a viewport-sized pool of wide gradient swatches; no per-entry controls,
-- per-frame work, or repeated tooltip scopes for large source dictionaries.
local W = require(script.Parent.Widgets)
local C = W.Colors
type Scope = W.Scope
export type Entry = { Key: string, Label: string?, Locations: { string }, Search: string?, Value: ColorSequence }
type App<Self> = {
    read BindTooltip: (Self, Scope, GuiObject, string, string | (() -> string)) -> (),
    read HideTooltip: (Self) -> (),
    read Scale: (Self) -> number
}
type Row = { Border: UIStroke, Button: TextButton, Entry: Entry?, Gradient: UIGradient, Selected: Frame }
local Grid = {}
function Grid.Layout(width: number, height: number, y: number, count: number)
    local columns = math.clamp(math.floor((width + 6) / 110), 1, 12)
    local cell = math.max(1, math.floor((width - (columns - 1) * 6) / columns))
    local rowHeight = math.max(54, math.ceil(height / 16))
    local stride = rowHeight + 6
    local total = math.ceil(count / columns)
    local canvas = math.max(0, total * stride - 6) + W.Metrics.ScrollTop + W.Metrics.ScrollBottom
    y = math.clamp(y, 0, math.max(0, canvas - height))
    local top = math.max(0, math.floor((y - W.Metrics.ScrollTop) / stride))
    return {
        Columns = columns,
        Width = cell,
        Height = rowHeight,
        Stride = stride,
        Canvas = canvas,
        Y = y,
        First = math.max(0, top - 1) * columns + 1,
        Last = math.min(count, (top + math.ceil(height / stride) + 1) * columns),
        Capacity = (math.ceil(height / stride) + 2) * columns
    }
end
function Grid.new<A>(scope: Scope, scroll: ScrollingFrame, app: A & App<A>, choose: (Entry) -> ())
    local api: any = {}
    local project: { Entry }, sources: { Entry }, rows: { Row } = {}, {}, {}
    local selected: string? = nil
    local revision = 0
    local last: string? = nil
    local drawing = false
    local alive = true
    local function entryAt(index: number): Entry
        return if index <= #project then project[index] else sources[index - #project]
    end
    local function short(value: unknown): string
        value = tostring(value):gsub("[\r\n]", " ")
        local stop = utf8.offset(value, 81)
        return if stop then value:sub(1, stop - 1) .. "..." else value
    end
    local function make(index: number): Row
        local row = { Entry = nil :: Entry? }
        row.Button = W.Button(scope, scroll, "", function()
            if row.Entry then
                choose(row.Entry)
            end
        end, { Name = "UsedGradient" .. index, BackgroundColor3 = C.Input })
        row.Border = W.Stroke(scope, row.Button, { Color = C.Border, Thickness = 1 })
        local swatch = W.Frame(scope, row.Button, {
            Name = "GradientSwatch",
            Position = UDim2.fromOffset(4, 4),
            Size = UDim2.new(1, -8, 1, -8),
            BackgroundTransparency = 0,
            BackgroundColor3 = Color3.new(1, 1, 1)
        })
        W.Corner(scope, swatch, W.Metrics.ControlRadius)
        row.Gradient = scope:New "UIGradient" { Parent = swatch } :: UIGradient
        local dot = W.Frame(scope, row.Button, {
            Name = "GradientSelected",
            Position = UDim2.new(1, -15, 0, 7),
            Size = UDim2.fromOffset(8, 8),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Accent,
            ZIndex = swatch.ZIndex + 1
        })
        W.Corner(scope, dot, 4)
        W.Stroke(scope, dot, { Color = C.Input, Thickness = 2 })
        row.Selected = dot
        app:BindTooltip(scope, row.Button, "Gradient", function()
            local entry = row.Entry
            if not entry then
                return ""
            end
            return short(entry.Label or entry.Locations[1] or "Project gradient")
                .. "\n"
                .. #entry.Value.Keypoints
                .. " keys / "
                .. #entry.Locations
                .. (if #entry.Locations == 1 then " use" else " uses")
                .. "\nClick to apply."
        end)
        return row
    end
    function api:Render()
        if drawing or not alive then
            return
        end
        drawing = true
        local scale = math.max(app:Scale(), 0.001)
        local window = scroll.AbsoluteWindowSize or scroll.AbsoluteSize
        local width = math.max(1, window.X / scale - W.Metrics.ScrollLeft - W.Metrics.ScrollRight)
        local height = math.max(1, window.Y / scale)
        local count = #project + #sources
        local layout = Grid.Layout(width, height, scroll.CanvasPosition.Y / scale, count)
        scroll.CanvasSize = UDim2.fromOffset(0, layout.Canvas)
        if math.abs(scroll.CanvasPosition.Y - layout.Y * scale) > 0.5 then
            scroll.CanvasPosition = Vector2.new(0, layout.Y * scale)
        end
        local key = layout.First
            .. ":"
            .. layout.Last
            .. ":"
            .. layout.Columns
            .. ":"
            .. layout.Width
            .. ":"
            .. layout.Height
            .. ":"
            .. revision
        if key ~= last then
            last = key
            app:HideTooltip()
            local used = {}
            local capacity = math.max(1, math.min(count, layout.Capacity))
            for index = layout.First, layout.Last do
                local slot = (index - 1) % capacity + 1
                used[slot] = true
                local entry = entryAt(index)
                local row = rows[slot]
                if not row then
                    row = make(slot)
                    rows[slot] = row
                end
                if not row.Entry or row.Entry.Key ~= entry.Key then
                    row.Gradient.Color = entry.Value
                end
                row.Entry = entry
                row.Button.Visible = true
                row.Button.LayoutOrder = index
                row.Button.Position = UDim2.fromOffset(
                    ((index - 1) % layout.Columns) * (layout.Width + 6),
                    math.floor((index - 1) / layout.Columns) * layout.Stride
                )
                row.Button.Size = UDim2.fromOffset(layout.Width, layout.Height)
                row.Selected.Visible = entry.Key == selected
                row.Border.Thickness = if row.Selected.Visible then 2 else 1
                W.SetColor(row.Border, "Color", if row.Selected.Visible then C.Accent else C.Border)
            end
            for slot, row in rows do
                if not used[slot] then
                    row.Entry = nil
                    row.Button.Visible = false
                end
            end
        end
        drawing = false
    end
    function api:Set(projectValues: { Entry }, sourceValues: { Entry }, key: string?)
        project = projectValues
        sources = sourceValues
        selected = key
        revision += 1
        self:Render()
    end
    function api:Select(key: string?)
        if selected ~= key then
            selected = key
            revision += 1
            self:Render()
        end
    end
    table.insert(
        scope,
        scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            api:Render()
        end)
    )
    for _, property in { "AbsoluteSize", "AbsoluteWindowSize" } do
        table.insert(
            scope,
            scroll:GetPropertyChangedSignal(property):Connect(function()
                api:Render()
            end)
        )
    end
    table.insert(scope, function()
        alive = false
        project = {}
        sources = {}
        rows = {}
    end)
    return api
end
return Grid
