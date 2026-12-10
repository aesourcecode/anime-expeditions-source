local W = require(script.Parent.Widgets)
type Scope = W.Scope
local C = W.Colors
local GAP, INSET = W.Metrics.PanelGap, W.Metrics.OuterInset
local RESERVED = 2 * (GAP + INSET)
type Panel = { Direction: number, Handle: TextButton, Key: "Layers" | "Properties" }
type Widths = { Layers: number, Properties: number, [("Layers" | "Properties")]: number }
return function(scope: Scope, desktop: Frame, app, layers: Frame, center: Frame, properties: Frame)
    local saved: { [string]: unknown } = if type(app.Session.PanelWidths) == "table"
        then app.Session.PanelWidths
        else {}
    local function valid(value: unknown, fallback: number): number
        return if type(value) == "number" and value == value and math.abs(value) < math.huge then value else fallback
    end
    app.PanelWidths = {
        Layers = math.clamp(valid(saved.Layers, 220), 220, 520),
        Properties = math.clamp(valid(saved.Properties, 380), 280, 660)
    }
    local left: TextButton = W.Button(scope, desktop, "", function() end, {
        Name = "LayersResizeHandle",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        ZIndex = 22000
    })
    local right: TextButton = W.Button(scope, desktop, "", function() end, {
        Name = "PropertiesResizeHandle",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        ZIndex = 22000
    })
    local actualLeft, actualRight = 220, 380
    local active: TextButton? = nil
    local visuals: { [TextButton]: Frame }, hovered: { [TextButton]: boolean } = {}, {}
    local function decorate(handle: TextButton)
        visuals[handle].Visible = hovered[handle] == true or active == handle
    end
    for _, handle in { left, right } do
        local visual = W.Frame(scope, handle, { Name = "ResizeAffordance", Visible = false })
        visuals[handle] = visual
        W.Frame(scope, visual, {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0, 2, 1, 0),
            BackgroundTransparency = 0.35,
            BackgroundColor3 = C.Accent
        })
        for _, x in { -2, 2 } do
            W.Frame(scope, visual, {
                Position = UDim2.new(0.5, x, 0.5, -13),
                Size = UDim2.fromOffset(1, 26),
                BackgroundTransparency = 0,
                BackgroundColor3 = C.Accent
            })
        end
        table.insert(
            scope,
            handle.MouseEnter:Connect(function()
                hovered[handle] = true
                decorate(handle)
            end)
        )
        table.insert(
            scope,
            handle.MouseLeave:Connect(function()
                hovered[handle] = false
                decorate(handle)
            end)
        )
        app:BindTooltip(
            scope,
            handle,
            "Resize panel",
            "Drag this border horizontally to resize the side panel. Hold Shift for larger steps (10 pixels by default). The canvas and playback controls adjust to the available space. Widths are saved with your editor preferences."
        )
    end
    local function layout()
        local width = desktop.Size.X.Offset
        local budget = math.max(500, width - RESERVED - 450)
        actualLeft = math.clamp(app.PanelWidths.Layers, 220, math.min(520, budget - 280))
        actualRight = math.clamp(app.PanelWidths.Properties, 280, math.min(660, budget - actualLeft))
        layers.Position = UDim2.fromOffset(INSET, 112)
        layers.Size = UDim2.new(0, actualLeft, 1, -154)
        properties.Position = UDim2.new(1, -actualRight - INSET, 0, 112)
        properties.Size = UDim2.new(0, actualRight, 1, -154)
        center.Position = UDim2.fromOffset(actualLeft + INSET + GAP, 112)
        center.Size = UDim2.new(1, -actualLeft - actualRight - RESERVED, 1, -154)
        left.Position = UDim2.fromOffset(actualLeft + INSET, 112)
        left.Size = UDim2.new(0, GAP, 1, -154)
        right.Position = UDim2.new(1, -actualRight - INSET - GAP, 0, 112)
        right.Size = UDim2.new(0, GAP, 1, -154)
    end
    const panels: { Panel } =
        { { Handle = left, Key = "Layers", Direction = 1 }, { Handle = right, Key = "Properties", Direction = -1 } }
    for _, item in panels do
        local handle, key, direction = item.Handle, item.Key, item.Direction
        table.insert(
            scope,
            handle.InputBegan:Connect(function(event: InputObject)
                if
                    event.UserInputType ~= Enum.UserInputType.MouseButton1
                    and event.UserInputType ~= Enum.UserInputType.Touch
                then
                    return
                end
                if not app.Alive or app.ModalScope or app.DropdownScope then
                    return
                end
                app.Hub:End(false, true)
                app:HideTooltip()
                local original: Widths = { Layers = app.PanelWidths.Layers, Properties = app.PanelWidths.Properties }
                local initial = if key == "Layers" then actualLeft else actualRight
                local other = if key == "Layers" then actualRight else actualLeft
                app.PanelWidths = { Layers = actualLeft, Properties = actualRight }
                local start = event.Position.X
                active = handle
                decorate(handle)
                app.Hub:Start(event, function(point: Vector2)
                    local maximum =
                        math.min(if key == "Layers" then 520 else 660, desktop.Size.X.Offset - RESERVED - 450 - other)
                    app.PanelWidths[key] = math.round(
                        W.SnapNumber(
                            initial + direction * (point.X - start) / math.max(app:Scale(), 0.001),
                            W.DragStep(app, "PixelSnap", 1),
                            if key == "Layers" then 220 else 280,
                            maximum
                        )
                    )
                    layout()
                    app:ShowDragReadout(key .. " panel", tostring(app.PanelWidths[key]) .. " px")
                end, function(cancelled)
                    active = nil
                    if cancelled then
                        app.PanelWidths = original
                        layout()
                    else
                        app:MarkSessionDirty()
                    end
                    decorate(handle)
                end, handle)
            end)
        )
    end
    table.insert(
        scope,
        app.Hub.Input.InputBegan:Connect(function(event: InputObject)
            if
                active
                and event.UserInputType == Enum.UserInputType.Keyboard
                and event.KeyCode == Enum.KeyCode.Escape
            then
                app.Hub:End(false, true)
            end
        end)
    )
    table.insert(scope, desktop:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
    table.insert(scope, function()
        if active then
            app.Hub:End(false, true)
        end
    end)
    layout()
end
