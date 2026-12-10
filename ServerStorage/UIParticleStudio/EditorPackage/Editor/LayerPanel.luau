local Fusion = require("@packages/Fusion")
local Model = require("./PresetModel")
local W = require(script.Parent.Widgets)
local C = W.Colors
type Scope = W.Scope
type Row = {
    Border: UIStroke,
    Controls: { TextButton },
    Enabled: TextLabel,
    Gui: Frame,
    Lock: TextLabel,
    Name: TextBox,
    PressedInput: InputObject?,
    Rename: (boolean?) -> (),
    Scope: Scope,
    Select: TextButton,
    Solo: TextLabel,
    Stripe: Frame,
    Target: number?,
    Title: TextLabel,
    Y: number?
}
type Drag = {
    Before: string?,
    Block: { string },
    Collapse: boolean,
    GrabY: number,
    Id: string,
    Ids: { [string]: boolean },
    Moved: boolean,
    Name: string,
    Order: { string },
    Point: Vector2,
    Project: unknown,
    Start: Vector2,
    Valid: boolean
}
type Editing = { Box: TextBox, Cancelled: boolean, Id: string, Title: TextLabel }
type Hub = {
    Drag: unknown,
    End: (Hub, boolean?, boolean?) -> (),
    FocusLost: RBXScriptSignal?,
    Input: { InputBegan: RBXScriptSignal, InputEnded: RBXScriptSignal },
    IsKeyDown: (Hub, Enum.KeyCode) -> boolean,
    Start: (Hub, InputObject, (Vector2) -> (), ((boolean) -> ())?, GuiObject) -> ()
}
type Preview = { Apply: (Preview, Model.Project, boolean) -> (), UpdateGuides: () -> () }
type App = {
    Alive: boolean,
    BindTooltip: (App, Scope, GuiObject, string, string) -> (),
    CancelLayerRename: (() -> ())?,
    ClearLayerSelection: (App) -> (),
    CloseDropdown: (App) -> (),
    Desktop: Frame,
    DocumentId: string,
    DropdownScope: unknown,
    HideTooltip: (App) -> (),
    Hub: Hub,
    LayerCommand: (App, string) -> (),
    ModalScope: unknown,
    Model: Model.Class,
    OpenLayerShortcuts: (App) -> (),
    OpenPresets: (App, string) -> (),
    Preview: Preview,
    Revision: unknown,
    Scale: (App) -> number,
    SoloId: string?,
    StartLayerRename: ((App) -> ())?,
    Status: (App, string, boolean?) -> (),
    TickLayerDrag: ((unknown, number) -> ())?,
    Touch: (App) -> (),
    Try: (App, () -> ()) -> boolean
}
return function(scope: Scope, parent: GuiObject, app: App)
    local headerControls: { [string]: { Button: TextButton, Icon: TextLabel } } = {}
    W.Text(scope, parent, "Layers", {
        Position = UDim2.fromOffset(10, 8),
        Size = UDim2.new(1, -124, 0, 24),
        Font = Enum.Font.SourceSansBold
    })
    for _, entry in
        {
            {
                "CopyLayer",
                "Duplicate",
                106,
                "Copy Layers",
                "Copy the selected layers, including its name, enabled state, design size, and all effect parameters. Locked layers can be copied. The clipboard is shared across particle projects and saved between story reopenings."
            },
            {
                "PasteLayer",
                "Import",
                74,
                "Paste Layers",
                "Insert copied layers at the front with fresh IDs, preserving their order and enabled states. Editor locks and solo state are not copied. Studio undo removes the pasted layers."
            },
            {
                "LayerShortcuts",
                "Options",
                42,
                "Editor Shortcuts",
                "Configure Studio keyboard shortcuts for copying and pasting properties, or for layer copy, paste, duplicate, rename, deletion, ordering, and visibility controls."
            }
        }
    do
        local button = W.Button(scope, parent, "", function()
            if entry[1] == "LayerShortcuts" then
                app:OpenLayerShortcuts()
            else
                app:LayerCommand(entry[1] :: string)
            end
        end, {
            Name = entry[1],
            Position = UDim2.new(1, -(entry[3] :: number), 0, 7),
            Size = UDim2.fromOffset(28, 28)
        })
        local icon = W.Icon(scope, button, entry[2] :: string, C.Text, { Size = UDim2.fromOffset(16, 16) })
        headerControls[entry[1] :: string] = { Button = button, Icon = icon }
        app:BindTooltip(scope, button, entry[4] :: string, entry[5] :: string)
    end
    local add = W.IconButton(scope, parent, "Add layer", "New", function()
        app:OpenPresets("Add")
    end, { Name = "AddLayer", Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 0, 30) })
    app:BindTooltip(
        scope,
        add,
        "Add layer",
        "Start blank or copy layers from a reusable preset. Layers are listed from front to back."
    )
    local scroll: ScrollingFrame = W.Scroll(scope, parent, {
        Name = "LayerList",
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        Position = UDim2.fromOffset(8, 80),
        Size = UDim2.new(1, -16, 1, -156)
    })
    local marker = W.Frame(scope, scroll, {
        Name = "LayerDropMarker",
        Visible = false,
        Size = UDim2.new(1, 0, 0, 64),
        BackgroundTransparency = 0.92,
        BackgroundColor3 = C.Accent,
        ZIndex = scroll.ZIndex + 1
    })
    W.Corner(scope, marker, W.Metrics.ControlRadius)
    W.Stroke(scope, marker, { Color = C.Accent, Thickness = 1, Transparency = 0.4 })
    local ghost = W.Frame(scope, app.Desktop, {
        Name = "LayerDragGhost",
        Visible = false,
        Size = UDim2.fromOffset(184, 32),
        BackgroundTransparency = 0.12,
        BackgroundColor3 = C.Raised,
        ZIndex = 25000
    })
    W.Corner(scope, ghost, W.Metrics.ControlRadius)
    W.Stroke(scope, ghost, { Color = C.Accent, Thickness = 1 })
    local ghostText = W.Text(scope, ghost, "", {
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -16, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local hint = W.Text(scope, parent, "", {
        Position = UDim2.new(0, 10, 1, -70),
        Size = UDim2.new(1, -20, 0, 22),
        TextSize = 10,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local presets = W.IconButton(scope, parent, "Reusable presets", "SaveCopy", function()
        app:OpenPresets("Manage")
    end, { Name = "OpenPresetBrowser", Position = UDim2.new(0, 10, 1, -40), Size = UDim2.new(1, -20, 0, 30) })
    app:BindTooltip(
        scope,
        presets,
        "Reusable presets",
        "Save project or layer templates, rename them, or use them to create another project. Templates are separate from project files."
    )
    local rows: { [string]: Row } = {}
    local rowHeight = 64
    local gap = 6
    local drag: Drag? = nil
    local editing: Editing? = nil
    local live = true
    local initialized = false
    local animating = false
    local document = app.DocumentId
    local function cancelRename()
        if editing then
            local entry = editing
            editing = nil
            entry.Box.Visible = false
            entry.Title.Visible = true
            entry.Box:ReleaseFocus()
        end
    end
    app.CancelLayerRename = cancelRename
    local function layerFor(id: string): Model.Layer?
        for _, layer in app.Model.Project.Layers do
            if layer.Id == id then
                return layer
            end
        end
        return nil
    end
    local function select(id: string)
        app.Model:Select(id)
    end
    local function modifiers()
        local hub = app.Hub
        return hub:IsKeyDown(Enum.KeyCode.LeftControl) or hub:IsKeyDown(Enum.KeyCode.RightControl) or hub:IsKeyDown(
            Enum.KeyCode.LeftMeta
        ) or hub:IsKeyDown(Enum.KeyCode.RightMeta),
            hub:IsKeyDown(Enum.KeyCode.LeftShift) or hub:IsKeyDown(Enum.KeyCode.RightShift)
    end
    local function gesture(id: string)
        local control, shift = modifiers()
        app.Model:SelectGesture(id, control, shift)
    end
    local function isPointerInput(event: InputObject?): boolean?
        return event
            and (
                event.UserInputType == Enum.UserInputType.MouseButton1
                or event.UserInputType == Enum.UserInputType.Touch
            )
    end
    local function releasePress(event: InputObject?)
        for _, row in rows do
            local pressed = row.PressedInput
            if
                pressed
                and (
                    not event
                    or (
                        pressed.UserInputType == event.UserInputType
                        and (event.UserInputType ~= Enum.UserInputType.Touch or pressed == event)
                    )
                )
            then
                row.PressedInput = nil
            end
        end
    end
    local function modelOrder(): { string }
        local order = {}
        for i = #app.Model.Project.Layers, 1, -1 do
            order[#order + 1] = app.Model.Project.Layers[i].Id
        end
        return order
    end
    local function placeRows(order: { string }, immediate: boolean?)
        for slot, id in order do
            local row = rows[id]
            if row then
                const target = (slot - 1) * (rowHeight + gap)
                const y = if immediate then target else row.Y or target + 12
                row.Target = target
                row.Y = y
                if y ~= target then
                    animating = true
                end
                row.Gui.Position = UDim2.fromOffset(0, y)
                row.Gui.Visible = not (
                    drag
                    and (drag :: Drag).Moved
                    and (drag :: Drag).Valid
                    and (drag :: Drag).Ids[id]
                )
            end
        end
        scroll.CanvasSize = UDim2.fromOffset(
            0,
            math.max(0, #order * (rowHeight + gap) - gap) + W.Metrics.ScrollTop + W.Metrics.ScrollBottom
        )
    end
    local function cancelDrag()
        if drag then
            app.Hub:End(false, true)
        end
    end
    local function moveDrag(point: Vector2)
        if not drag then
            return
        end
        drag.Point = point
        local scale = math.max(app:Scale(), 0.001)
        if (point - drag.Start).Magnitude >= 4 * scale then
            drag.Moved = true
        end
        if not drag.Moved then
            return
        end
        local p = (point - app.Desktop.AbsolutePosition) / scale
        ghostText.Text = if #drag.Block > 1 then #drag.Block .. " layers" else drag.Name
        ghost.Position = UDim2.fromOffset(
            math.clamp(p.X + 16, 0, math.max(0, app.Desktop.Size.X.Offset - 184)),
            math.clamp(p.Y + 12, 0, math.max(0, app.Desktop.Size.Y.Offset - 32))
        )
        ghost.Visible = true
        drag.Valid = W.Contains(scroll, point)
        marker.Visible = drag.Valid
        if not drag.Valid then
            placeRows(modelOrder(), false)
            return
        end
        -- Slot math uses the fixed row grid, never the moving rows' bounds. This prevents
        -- oscillation while neighbors are animating out of the way.
        local center = (point.Y - scroll.AbsolutePosition.Y) / scale
            + scroll.CanvasPosition.Y
            - W.Metrics.ScrollTop
            - drag.GrabY
            + rowHeight * 0.5
        local remaining = {}
        for _, id in drag.Order do
            if not drag.Ids[id] then
                remaining[#remaining + 1] = id
            end
        end
        local slot = math.clamp(math.floor((center + gap * 0.5) / (rowHeight + gap)) + 1, 1, #remaining + 1)
        drag.Before = remaining[slot]
        local order = table.clone(remaining)
        for i, id in drag.Block do
            table.insert(order, slot + i - 1, id)
        end
        placeRows(order, false)
        marker.Position = UDim2.fromOffset(0, (slot - 1) * (rowHeight + gap))
        marker.Size = UDim2.new(1, 0, 0, #drag.Block * (rowHeight + gap) - gap)
    end
    local function startDrag(id: string, grip: GuiObject, event: InputObject)
        if not isPointerInput(event) then
            return
        end
        if not app.Alive or app.ModalScope or (drag and drag.Id == id) then
            return
        end
        -- Only deduplicate within this press. Retaining an InputObject after release can
        -- suppress later clicks when the mouse input is reused.
        local row = rows[id]
        if row.PressedInput then
            return
        end
        row.PressedInput = event
        app:CloseDropdown()
        app.Hub:End(false, true)
        cancelRename()
        local control, shift = modifiers()
        if control or shift then
            gesture(id)
            return
        end
        local collapse = app.Model.SelectedIds[id] and app.Model:SelectionCount() > 1
        if not app.Model.SelectedIds[id] then
            select(id)
        end
        if app.Model:IsLocked() then
            if collapse then
                select(id)
            end
            return
        end
        local point = Vector2.new(event.Position.X, event.Position.Y)
        local order = modelOrder()
        local ids = table.clone(app.Model.SelectedIds)
        local block = {}
        for _, key in order do
            if ids[key] then
                block[#block + 1] = key
            end
        end
        drag = {
            Id = id,
            Ids = ids,
            Block = block,
            Collapse = collapse,
            Start = point,
            Point = point,
            Name = (layerFor(id) :: Model.Layer).Name or "Particles",
            Project = app.Model.Project,
            Moved = false,
            Valid = false,
            Order = order,
            GrabY = math.clamp(
                (point.Y - rows[id].Gui.AbsolutePosition.Y) / math.max(app:Scale(), 0.001),
                0,
                rowHeight
            )
        }
        app:HideTooltip()
        app.Hub:Start(event, moveDrag, function(cancelled)
            local finished = drag
            drag = nil
            local row = finished and rows[finished.Id]
            if row then
                row.PressedInput = nil
            end
            if not live or not app.Alive then
                return
            end
            marker.Visible = false
            ghost.Visible = false
            if
                finished
                and finished.Moved
                and finished.Valid
                and not cancelled
                and finished.Project == app.Model.Project
            then
                local movedRow = rows[finished.Id]
                if movedRow then
                    movedRow.Y = movedRow.Target
                end
                app:Try(function()
                    app.Model:Reorder(finished.Id, finished.Before)
                end)
            end
            if finished and not finished.Moved and finished.Collapse and not cancelled then
                select(finished.Id)
            end
            placeRows(modelOrder(), false)
        end, grip)
    end
    local tickDrag = function(_: unknown, dt: number)
        if not live or not app.Alive then
            return
        end
        if drag and drag.Moved and drag.Valid then
            local point = drag.Point
            local at, size = scroll.AbsolutePosition, scroll.AbsoluteSize
            local scale = math.max(app:Scale(), 0.001)
            local edge = 24 * scale
            local direction = if point.Y < at.Y + edge then -1 else if point.Y > at.Y + size.Y - edge then 1 else 0
            if direction ~= 0 then
                local maximum = math.max(
                    0,
                    #app.Model.Project.Layers * (rowHeight + gap)
                        - gap
                        + W.Metrics.ScrollTop
                        + W.Metrics.ScrollBottom
                        - size.Y / scale
                )
                scroll.CanvasPosition = Vector2.new(
                    0,
                    math.clamp(scroll.CanvasPosition.Y + direction * math.min(dt, 0.1) * 180, 0, maximum)
                )
                moveDrag(point)
            end
        end
        if not animating then
            return
        end
        animating = false
        local alpha = 1 - math.exp(-22 * math.clamp(dt, 0, 0.1))
        for _, row in rows do
            -- placeRows initializes every row before starting animation.
            const y, target = row.Y :: number, row.Target :: number
            if y ~= target then
                local nextY = y + (target - y) * alpha
                if math.abs(nextY - target) < 0.1 then
                    nextY = target
                else
                    animating = true
                end
                row.Y = nextY
                row.Gui.Position = UDim2.fromOffset(0, nextY)
            end
        end
    end
    app.TickLayerDrag = tickDrag
    table.insert(
        scope,
        scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            if drag then
                moveDrag(drag.Point)
            end
        end)
    )
    table.insert(scope, app.Hub.Input.InputEnded:Connect(releasePress))
    if app.Hub.FocusLost then
        table.insert(
            scope,
            app.Hub.FocusLost:Connect(function()
                releasePress(nil)
            end)
        )
    end
    table.insert(
        scope,
        app.Hub.Input.InputBegan:Connect(function(event)
            if event.UserInputType == Enum.UserInputType.Keyboard and event.KeyCode == Enum.KeyCode.Escape then
                cancelDrag()
                cancelRename()
                releasePress(nil)
            end
        end)
    )
    local function buildRow(id: string)
        local listScope = Fusion.innerScope(scope)
        local row: Frame =
            W.Frame(listScope, scroll, { Name = "LayerRow_" .. id, Size = UDim2.new(1, 0, 0, rowHeight) })
        local selected: TextButton = W.Button(listScope, row, "", function(input)
            -- Mouse/touch selection happens on press, before a possible drag. Activated
            -- is only the keyboard/gamepad fallback, so release cannot toggle a Ctrl
            -- selection twice or collapse a dragged selection.
            if isPointerInput(input) or not app.Alive or app.ModalScope then
                return
            end
            app:Try(function()
                gesture(id)
            end)
        end, { Name = "SelectLayer_" .. id, Size = UDim2.fromScale(1, 1), AutoButtonColor = false })
        local border = W.Stroke(listScope, selected, {
            Color = C.Border,
            Thickness = 1,
            Transparency = 0.35,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        })
        local stripe = W.Frame(listScope, row, {
            Position = UDim2.fromOffset(0, 8),
            Size = UDim2.new(0, 2, 1, -16),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Border,
            ZIndex = row.ZIndex + 2
        })
        local grip: TextButton = W.Button(listScope, row, "", function() end, {
            Name = "LayerGrip_" .. id,
            Position = UDim2.fromOffset(3, 0),
            Size = UDim2.new(0, 17, 1, 0),
            BackgroundTransparency = 1,
            ZIndex = row.ZIndex + 4
        })
        for x = 0, 1 do
            for y = 0, 2 do
                W.Frame(listScope, grip, {
                    Position = UDim2.new(0, 4 + x * 5, 0.5, -7 + y * 5),
                    Size = UDim2.fromOffset(2, 2),
                    BackgroundTransparency = 0,
                    BackgroundColor3 = C.Muted
                })
            end
        end
        app:BindTooltip(
            listScope,
            grip,
            "Reorder layer",
            "Drag any empty part of the row up or down to move the layer. Rows move aside as you drag. The top layer renders in front. Drop to commit; Escape cancels. Drag near an edge to scroll."
        )
        table.insert(
            listScope,
            grip.InputBegan:Connect(function(event)
                startDrag(id, grip, event)
            end)
        )
        local title: TextLabel = W.Text(listScope, row, "", {
            Name = "LayerTitle_" .. id,
            Position = UDim2.fromOffset(25, 3),
            Size = UDim2.new(1, -57, 0, W.RowHeight(app)),
            TextTruncate = Enum.TextTruncate.AtEnd,
            Font = Enum.Font.SourceSansSemibold,
            ZIndex = row.ZIndex + 3
        })
        local name: TextBox
        name = W.Box(listScope, row, "", function(text)
            local current = editing
            if not current or current.Id ~= id then
                return
            end
            editing = nil
            name.Visible = false
            title.Visible = true
            if not current.Cancelled and app.Alive then
                app:Try(function()
                    if not app.Model.SelectedIds[id] then
                        select(id)
                    end
                    app.Model:Rename(text)
                end)
            end
            local layer = layerFor(id)
            if layer then
                name.Text = layer.Name or "Particles"
            end
        end, {
            Name = "LayerName_" .. id,
            Position = UDim2.fromOffset(24, 2),
            Size = UDim2.new(1, -55, 0, W.RowHeight(app)),
            Visible = false,
            ZIndex = row.ZIndex + 6
        })
        local function beginRename(preserveSelection: boolean?)
            if app.Model.Locks[id] then
                app:Status("Unlock this layer before renaming it", true)
                return
            end
            cancelRename()
            if not preserveSelection then
                select(id)
            end
            name.Text = (layerFor(id) :: Model.Layer).Name or "Particles"
            name.Visible = true
            title.Visible = false
            editing = { Id = id, Box = name, Title = title, Cancelled = false }
            name:CaptureFocus()
            name.CursorPosition = #name.Text + 1
            name.SelectionStart = 1
        end
        local rename = W.Button(listScope, row, "", function()
            beginRename(false)
        end, {
            Name = "RenameLayer_" .. id,
            Position = UDim2.new(1, -28, 0, 4),
            Size = UDim2.fromOffset(24, 24),
            BackgroundTransparency = 1,
            ZIndex = row.ZIndex + 4
        })
        W.Icon(listScope, rename, "Rename", C.Muted, { Size = UDim2.fromOffset(14, 14) })
        app:BindTooltip(
            listScope,
            rename,
            "Rename layer",
            "Click the pencil to edit the layer name. Enter or clicking away saves; Escape cancels. Clicking the name normally selects the layer."
        )
        local controls: { TextButton } = {}
        local function control(
            suffix: string,
            icon: string,
            x: number,
            help: string,
            action: () -> ()
        ): (TextButton, TextLabel)
            local button: TextButton = W.Button(listScope, row, "", function()
                app:Try(function()
                    select(id)
                    action()
                end)
            end, {
                Name = suffix .. "_" .. id,
                Position = UDim2.fromOffset(x, W.RowHeight(app) + 4),
                Size = UDim2.fromOffset(28, 26),
                BackgroundTransparency = 1,
                ZIndex = row.ZIndex + 3
            })
            local symbol =
                W.Icon(listScope, button, icon, C.Muted, { Name = "LayerControlIcon", Size = UDim2.fromOffset(16, 16) })
            app:BindTooltip(
                listScope,
                button,
                ({
                    LayerEnabled = "Enable layer",
                    LayerSolo = "Solo layer",
                    LayerLock = "Lock layer",
                    DuplicateLayer = "Duplicate layer",
                    DeleteLayer = "Delete layer"
                })[suffix],
                help
            )
            table.insert(
                listScope,
                button.MouseEnter:Connect(function()
                    button.BackgroundTransparency = 0
                    W.SetColor(symbol, "TextColor3", if icon == "Delete" then C.Error else C.Text)
                end)
            )
            table.insert(
                listScope,
                button.MouseLeave:Connect(function()
                    button.BackgroundTransparency = 1
                    local layer = layerFor(id)
                    local active = (suffix == "LayerEnabled" and layer and layer.Enabled ~= false)
                        or (suffix == "LayerSolo" and app.SoloId == id)
                        or (suffix == "LayerLock" and app.Model.Locks[id])
                    W.SetColor(symbol, "TextColor3", if active then C.Accent else C.Muted)
                end)
            )
            controls[#controls + 1] = button
            return button, symbol
        end
        local _, enabledIcon = control(
            "LayerEnabled",
            "Visible",
            22,
            "Toggle whether this layer renders. An open, highlighted eye means enabled. A crossed-out eye means disabled. This setting is exported.",
            function()
                app.Model:ToggleEnabled()
            end
        )
        local _, soloIcon = control(
            "LayerSolo",
            "Solo",
            55,
            "Toggle solo preview for this layer. Highlighted headphones mean solo is active. Solo is never exported.",
            function()
                app.SoloId = if app.SoloId == id then nil else id
                app.Preview:Apply(app.Model.Project, false)
                app:Touch()
            end
        )
        local _, lockIcon = control(
            "LayerLock",
            "Lock",
            88,
            "Toggle protection against edits, dragging, reordering, and deletion. A filled, highlighted lock means locked. Locking is never exported.",
            function()
                cancelRename()
                app.Model.Locks[id] = not app.Model.Locks[id]
                app.Preview.UpdateGuides()
                app:Touch()
            end
        )
        control(
            "DuplicateLayer",
            "Duplicate",
            121,
            "Copy this layer with a new ID. The copy appears in front.",
            function()
                app.Model:Duplicate()
            end
        )
        control(
            "DeleteLayer",
            "Delete",
            154,
            "Delete this layer. Undo restores it. A project must retain at least one layer.",
            function()
                app.Model:Remove()
            end
        )
        local function backgroundDrag(event: InputObject)
            local point = Vector2.new(event.Position.X, event.Position.Y)
            if W.Contains(rename, point) or (name.Visible and W.Contains(name, point)) then
                return
            end
            for _, control in controls do
                if W.Contains(control, point) then
                    return
                end
            end
            startDrag(id, selected, event)
        end
        table.insert(listScope, selected.InputBegan:Connect(backgroundDrag))
        table.insert(listScope, title.InputBegan:Connect(backgroundDrag))
        app:BindTooltip(
            listScope,
            title,
            "Select or move layer",
            "Click to select. Ctrl/Cmd-click toggles a layer; Shift-click selects a range; Ctrl/Cmd+Shift adds a range. Drag selected rows together. Click empty Layers space or click the canvas without dragging to deselect. The row icons act on their own layer."
        )
        rows[id] = {
            Scope = listScope,
            Gui = row,
            Select = selected,
            Border = border,
            Stripe = stripe,
            Name = name,
            Title = title,
            Enabled = enabledIcon,
            Solo = soloIcon,
            Lock = lockIcon,
            Controls = controls,
            Rename = beginRename
        }
    end
    function app.StartLayerRename(self: App)
        local id = self.Model.SelectedId
        local row = if id then rows[id] else nil
        if row then
            row.Rename(true)
        end
    end
    W.Watch(scope, app.Revision, function()
        if drag and drag.Project ~= app.Model.Project then
            cancelDrag()
        end
        if editing and editing.Id ~= app.Model.SelectedId then
            cancelRename()
        end
        local reset = document ~= app.DocumentId
        document = app.DocumentId
        if reset then
            cancelDrag()
            cancelRename()
            releasePress(nil)
        end
        local ids = {}
        local wanted = {}
        for _, layer in app.Model.Project.Layers do
            table.insert(ids, layer.Id)
            wanted[layer.Id] = true
        end
        rowHeight = W.RowHeight(app) + 34
        for id, row in rows do
            if not wanted[id] then
                if editing and editing.Id == id then
                    cancelRename()
                end
                rows[id] = nil
                Fusion.doCleanup(row.Scope)
            end
        end
        for _, id in ids do
            if not rows[id] then
                buildRow(id)
            end
        end
        for index, layer in app.Model.Project.Layers do
            local row = rows[layer.Id]
            local selected = app.Model.SelectedIds[layer.Id] == true
            local locked = app.Model.Locks[layer.Id] == true
            row.Gui.LayoutOrder = #ids - index
            row.Gui.Size = UDim2.new(1, 0, 0, rowHeight)
            row.Name.Size = UDim2.new(1, -55, 0, W.RowHeight(app))
            row.Name.TextEditable = not locked
            row.Title.Size = UDim2.new(1, -57, 0, W.RowHeight(app))
            row.Title.Text = layer.Name or "Particles"
            if not row.Name:IsFocused() then
                row.Name.Text = layer.Name or "Particles"
            end
            for _, button in row.Controls do
                button.Position = UDim2.fromOffset(button.Position.X.Offset, W.RowHeight(app) + 4)
            end
            W.SetColor(row.Select, "BackgroundColor3", if selected then C.Raised else C.Panel)
            W.SetColor(row.Stripe, "BackgroundColor3", C.Accent)
            row.Stripe.Visible = selected
            W.SetColor(row.Border, "Color", if selected then C.Accent else C.Border)
            W.SetColor(row.Title, "TextColor3", if layer.Enabled == false then C.Muted else C.Muted)
            W.SetIcon(row.Enabled, if layer.Enabled == false then "Hidden" else "Visible", layer.Enabled ~= false)
            W.SetIcon(row.Solo, "Solo", app.SoloId == layer.Id)
            W.SetIcon(row.Lock, "Lock", locked)
            W.SetColor(row.Enabled, "TextColor3", if layer.Enabled == false then C.Muted else C.Accent)
            W.SetColor(row.Solo, "TextColor3", if app.SoloId == layer.Id then C.Accent else C.Muted)
            W.SetColor(row.Lock, "TextColor3", if locked then C.Accent else C.Muted)
        end
        if drag and drag.Moved then
            moveDrag(drag.Point)
        else
            placeRows(modelOrder(), not initialized or reset)
        end
        initialized = true
        headerControls.CopyLayer.Button.Interactable = app.Model:SelectionCount() > 0
        headerControls.CopyLayer.Icon.TextTransparency = if app.Model:SelectionCount() > 0 then 0 else 0.55
        hint.Text = if app.SoloId
            then "Solo preview active"
            else if app.Model:SelectionCount() > 1
                then app.Model:SelectionCount() .. " selected / Ctrl toggle / Shift range"
                else "Ctrl/Cmd toggle / Shift range / drag to move"
    end)
    local function clearOnEmpty(event: InputObject)
        if
            event.UserInputType ~= Enum.UserInputType.MouseButton1
            and event.UserInputType ~= Enum.UserInputType.Touch
        then
            return
        end
        if app.ModalScope or app.DropdownScope or app.Hub.Drag then
            return
        end
        local point = Vector2.new(event.Position.X, event.Position.Y)
        if not W.Contains(scroll, point) then
            return
        end
        if point.X >= scroll.AbsolutePosition.X + scroll.AbsoluteSize.X - scroll.ScrollBarThickness - 4 then
            return
        end
        for _, row in rows do
            if W.Contains(row.Gui, point) then
                return
            end
        end
        app:ClearLayerSelection()
    end
    table.insert(scope, scroll.InputBegan:Connect(clearOnEmpty))
    table.insert(scope, parent.InputBegan:Connect(clearOnEmpty))
    table.insert(scope, function()
        live = false
        cancelDrag()
        editing = nil
        table.clear(rows)
        if app.CancelLayerRename == cancelRename then
            app.CancelLayerRename = nil
        end
        if app.TickLayerDrag == tickDrag then
            app.TickLayerDrag = nil
        end
    end)
end
