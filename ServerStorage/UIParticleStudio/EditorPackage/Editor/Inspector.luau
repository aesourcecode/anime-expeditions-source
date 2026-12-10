const Fusion = require("@packages/Fusion")
local S = require(script.Parent.Schema)
local W = require(script.Parent.Widgets)
local TextureInfo = require(script.Parent.TextureInfo)
local PropertyInput = require(script.Parent.PropertyInput)
local C = W.Colors
type Field = {
    Automatic: boolean?,
    Default: unknown,
    Group: { Default: { [string]: unknown } }?,
    Help: string,
    Kind: string,
    Label: string?,
    Name: string,
    Options: ({ string } | { number })?,
    Path: string
}
type Group = {
    Default: { [string]: unknown }?,
    Fields: { Field },
    Help: string,
    Key: string?,
    Name: string,
    Title: string
}
type Row = { Field: Field, Frame: Frame }
type Section = {
    Collapsed: boolean,
    Contents: Frame,
    Frame: Frame,
    Group: Group,
    Header: TextButton,
    Indicator: TextLabel,
    Rows: { Row },
    Toggle: TextButton?
}
type Scope = W.Scope
type Config = {
    AllocationMode: string?,
    Textures: { string }?,
    [string]: unknown
}
type Layer = { Config: Config, Name: string? }
type InspectorSession = {
    Anchor: string?,
    Collapsed: { [string]: boolean }?,
    Expanded: { [string]: boolean }?,
    Search: string?,
    Selected: { string }?
}
type Model = {
    Config: Config,
    DocumentId: string,
    IsLocked: (self: Model) -> boolean,
    IsMixed: (self: Model, path: string, component: string?) -> boolean,
    Selected: (self: Model) -> Layer?,
    SelectedLayers: (self: Model) -> { Layer },
    SelectionCount: (self: Model) -> number,
    Set: (self: Model, path: string, value: unknown) -> (),
    SetCanvasSize: (self: Model, size: Vector2?) -> (),
    SetComponent: (self: Model, path: string, component: string, value: number | UDim) -> (),
    Transform: (self: Model, transform: (Config) -> Config, group: string?, label: string?) -> (),
    UnusedReason: (self: Model, path: string) -> string?,
    Update: (self: Model, path: "CanvasSize", transform: (Vector2?) -> Vector2, group: string?) -> ()
}
type Hub = {
    Drag: unknown,
    IsKeyDown: (self: Hub, key: Enum.KeyCode) -> boolean
}
type Dimensions = {
    Watch: (self: Dimensions, scope: Scope, update: ({ Size: Vector2?, Status: string }) -> ()) -> (string?) -> ()
}
type App = {
    BindTooltip: (self: App, scope: Scope, gui: GuiObject, name: string, help: string | (() -> string)) -> (),
    ClaimLayerShortcuts: ((self: App) -> ())?,
    ClearPropertySelection: (self: App) -> (),
    DropdownScope: Scope?,
    GetInspectorSession: (self: App) -> InspectorSession,
    GetSelectedProperties: (self: App) -> { string },
    Hub: Hub,
    InspectorOpenSections: { [string]: boolean }?,
    MarkSessionDirty: (self: App) -> (),
    ModalScope: Scope?,
    Model: Model,
    OpenBlend: (self: App, field: Field) -> (),
    OpenCurve: (self: App, field: Field) -> (),
    OpenLayerShortcuts: (self: App) -> (),
    OpenList: (self: App, field: Field) -> (),
    OpenTextureSetup: (self: App) -> (),
    OpenTextures: (self: App, field: Field) -> (),
    Preview: { Settings: { Width: number, Height: number }, UpdateGuides: () -> () },
    PropertyCommand: (self: App, command: string) -> (),
    RefreshInspector: (self: App) -> (),
    RefreshPropertySelection: (self: App) -> (),
    Revision: Fusion.Value<number>,
    SelectProperty: (self: App, path: string) -> (),
    Session: { Inspector: InspectorSession? },
    TextureInfo: Dimensions,
    Try: (self: App, action: () -> ()) -> boolean
}
return function(scope: Scope, parent: GuiObject, app: App)
    local saved: InspectorSession = if type(app.Session.Inspector) == "table" then app.Session.Inspector else {}
    local collapsed: { [string]: boolean } = if type(saved.Collapsed) == "table" then saved.Collapsed else {}
    local expanded: { [string]: boolean } = if type(saved.Expanded) == "table" then saved.Expanded else {}
    if collapsed.Rotation == nil then
        collapsed.Rotation = collapsed["Rotation & flutter"]
    end
    local title = W.Text(scope, parent, "Properties", {
        Name = "PropertiesTitle",
        Position = UDim2.fromOffset(10, 8),
        Size = UDim2.new(1, -124, 0, 24),
        Font = Enum.Font.SourceSansBold,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local search: TextBox = W.SearchBox(scope, parent, if type(saved.Search) == "string" then saved.Search else "", {
        Name = "ParameterSearch",
        PlaceholderText = "Filter properties...",
        Position = UDim2.fromOffset(10, 38),
        Size = UDim2.new(1, -20, 0, 30)
    })
    local scroll: ScrollingFrame = W.Scroll(scope, parent, {
        Name = "ParameterScroller",
        Position = UDim2.fromOffset(6, 76),
        Size = UDim2.new(1, -12, 1, -114)
    })
    W.List(scope, scroll, 6)
    local emptySelection = W.Text(
        scope,
        parent,
        "Select a layer to edit its properties.\nCtrl/Cmd-click adds layers; Shift-click selects a range.",
        {
            Name = "NoLayerSelection",
            Position = UDim2.fromOffset(16, 88),
            Size = UDim2.new(1, -32, 0, 84),
            TextWrapped = true,
            TextColor3 = C.Muted,
            Visible = false
        }
    )
    local groups: { Section } = {}
    local geometries: { (number) -> () } = {}
    local selected: { [string]: boolean }, visiblePaths: { string }, selectionPaint: { () -> () } = {}, {}, {}
    local anchor: string? = if type(saved.Anchor) == "string" then saved.Anchor else nil
    local document = app.Model.DocumentId
    for _, path in if type(saved.Selected) == "table" then saved.Selected else {} do
        if type(path) == "string" and S.ByPath[path] then
            selected[path] = true
        end
    end
    local function keyDown(key: Enum.KeyCode): boolean
        return app.Hub:IsKeyDown(key)
    end
    table.insert(scope, function()
        table.clear(selected)
    end)
    function app:GetSelectedProperties(): { string }
        local paths: { string } = {}
        for _, path in visiblePaths do
            if selected[path] then
                paths[#paths + 1] = path
            end
        end
        return paths
    end
    function app:SelectProperty(path: string)
        local target = table.find(visiblePaths, path)
        if not target or self.ModalScope or self.DropdownScope or self.Hub.Drag then
            return
        end
        if self.ClaimLayerShortcuts then
            self:ClaimLayerShortcuts()
        end
        local control = keyDown(Enum.KeyCode.LeftControl)
            or keyDown(Enum.KeyCode.RightControl)
            or keyDown(Enum.KeyCode.LeftMeta)
            or keyDown(Enum.KeyCode.RightMeta)
        local shift = keyDown(Enum.KeyCode.LeftShift) or keyDown(Enum.KeyCode.RightShift)
        if shift then
            local first = table.find(visiblePaths, anchor :: string) or target
            if not control then
                table.clear(selected)
            end
            for i = math.min(first, target), math.max(first, target) do
                selected[visiblePaths[i]] = true
            end
            if not anchor or not table.find(visiblePaths, anchor) then
                anchor = path
            end
        elseif control then
            selected[path] = if selected[path] then nil else true
            anchor = path
        elseif selected[path] then
            selected[path] = nil
            if anchor == path then
                anchor = nil
            end
        else
            table.clear(selected)
            selected[path] = true
            anchor = path
        end
        self:RefreshPropertySelection()
        self:MarkSessionDirty()
    end
    function app:ClearPropertySelection()
        table.clear(selected)
        anchor = nil
        self:RefreshPropertySelection()
        self:MarkSessionDirty()
    end
    local copy = W.Button(scope, parent, "", function()
        app:PropertyCommand("CopyProperties")
    end, { Name = "CopyProperties", Position = UDim2.new(1, -106, 0, 7), Size = UDim2.fromOffset(28, 28) })
    local copyIcon = W.Icon(scope, copy, "Duplicate", C.Text, { Size = UDim2.fromOffset(16, 16) })
    local paste = W.Button(scope, parent, "", function()
        app:PropertyCommand("PasteProperties")
    end, { Name = "PasteProperties", Position = UDim2.new(1, -74, 0, 7), Size = UDim2.fromOffset(28, 28) })
    local pasteIcon = W.Icon(scope, paste, "Import", C.Text, { Size = UDim2.fromOffset(16, 16) })
    local shortcuts = W.Button(scope, parent, "", function()
        app:OpenLayerShortcuts()
    end, { Name = "PropertyShortcuts", Position = UDim2.new(1, -42, 0, 7), Size = UDim2.fromOffset(28, 28) })
    W.Icon(scope, shortcuts, "Options", C.Text, { Size = UDim2.fromOffset(16, 16) })
    app:BindTooltip(scope, copy, "Copy Properties", function()
        return "Copy the selected property values. Click names to select, Ctrl/Cmd-click to toggle, Shift-click for a range, or Ctrl/Cmd+Shift-click to add a range. Compound values are copied whole. This clipboard is shared across projects and story reopenings.\n\n"
            .. table.concat(app:GetSelectedProperties(), "\n")
    end)
    app:BindTooltip(
        scope,
        paste,
        "Paste Properties",
        "Apply the copied values by property name to the selected layer, regardless of the currently highlighted properties. Missing optional groups are added with their normal defaults. Inactive values remain saved until their mode uses them. Other values are preserved. One Studio undo restores the entire paste."
    )
    app:BindTooltip(
        scope,
        shortcuts,
        "Property Shortcuts",
        "Assign keyboard shortcuts to Copy Properties and Paste Properties using Studio's Customize Shortcuts. Input fields retain normal text copy/paste."
    )
    local summary = W.Text(scope, parent, "", {
        Name = "PropertySelectionSummary",
        Position = UDim2.new(0, 10, 1, -29),
        Size = UDim2.new(1, -50, 0, 22),
        TextSize = 10,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local clear = W.Button(scope, parent, "", function()
        app:ClearPropertySelection()
    end, {
        Name = "ClearPropertySelection",
        Position = UDim2.new(1, -34, 1, -29),
        Size = UDim2.fromOffset(24, 22),
        BackgroundTransparency = 1
    })
    W.Icon(scope, clear, "Close", C.Muted, { Size = UDim2.fromOffset(14, 14) })
    app:BindTooltip(
        scope,
        clear,
        "Clear Property Selection",
        "Clear the highlighted rows. Copied values remain available to paste."
    )
    app:BindTooltip(scope, summary, "Property Selection", function()
        return "Click a name to select it, or click a selected name again to deselect it. Click empty Properties space to clear selection. Ctrl/Cmd toggles individual rows; Shift selects a range. Ctrl/Cmd+Shift adds a range. Hidden rows are removed from selection. Values can still be edited normally.\n\n"
            .. table.concat(app:GetSelectedProperties(), "\n")
    end)
    function app:RefreshPropertySelection()
        local count = #(self:GetSelectedProperties() :: { string })
        summary.Text = if count == 0
            then "Click names / Ctrl toggle / Shift range"
            else count .. (if count == 1 then " property selected" else " properties selected")
        clear.Visible = count > 0
        copy.Interactable = count > 0
        copyIcon.TextTransparency = if count > 0 then 0 else 0.55
        paste.Interactable = not self.Model:IsLocked()
        pasteIcon.TextTransparency = if self.Model:IsLocked() then 0.55 else 0
        for _, paint in selectionPaint do
            paint()
        end
    end
    local function guarded(action: () -> ())
        return function()
            app:Try(action)
        end
    end
    local function fieldRow(contents: Instance, f: Field, order: number)
        local row = W.Frame(scope, contents, {
            Name = "Property_" .. f.Path,
            Size = UDim2.new(1, 0, 0, 28),
            LayoutOrder = order,
            BackgroundTransparency = 0,
            BackgroundColor3 = if order % 2 == 0 then C.Panel else C.Background
        })
        local labelText = if f.Kind == "canvas" then "Aspect ratio" else f.Label or f.Name:gsub("(%l)(%u)", "%1 %2")
        local props = {
            Name = "Parameter_" .. f.Path,
            Position = UDim2.fromOffset(4, 0),
            Size = UDim2.new(0.45, -5, 0, 28),
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.SourceSans,
            BackgroundTransparency = 1
        }
        local label = if f.Kind == "readonly"
            then W.Text(scope, row, labelText, props)
            else W.Button(scope, row, labelText, function()
                app:SelectProperty(f.Path)
            end, props)
        scope:New "UIPadding" { Parent = label, PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }
        if f.Kind ~= "readonly" then
            label.AutoButtonColor = false
            label.Interactable = true
            selectionPaint[#selectionPaint + 1] = function()
                local active = selected[f.Path] == true
                label.BackgroundTransparency = if active then 0 else 1
                W.SetColor(label, "BackgroundColor3", C.Accent)
                W.SetColor(
                    label,
                    "TextColor3",
                    if active
                        then C.Background
                        else if app.Model:UnusedReason(f.Path) or app.Model:IsLocked() then C.Muted else C.Text
                )
                W.SetColor(
                    row,
                    "BackgroundColor3",
                    if active then C.Raised else if order % 2 == 0 then C.Panel else C.Background
                )
            end
        end
        local function help()
            local reason = app.Model:UnusedReason(f.Path)
            local automatic = f.Automatic and app.Model.Config.AllocationMode ~= "Manual"
            return (
                if reason
                    then (if automatic then "Automatic allocation: " else "Currently unused: ") .. reason .. (if automatic
                        then "\n\n"
                        else " Saved values are retained.\n\n")
                    else ""
            )
                .. f.Help
                .. (if app.Model:SelectionCount() > 1
                    then "\n\nChanges apply to all selected layers in one Studio undo step. Different values display Multiple values. Sequence edits start from the active layer."
                    else "")
                .. (if f.Kind == "range"
                    then " Type a number to set both bounds, or Min - Max to set a random range. Expand the arrow to edit components separately."
                    else "")
                .. (
                    if f.Kind ~= "readonly"
                        then "\n\nClick this name to select it for copying. Ctrl/Cmd toggles; Shift selects a range."
                        else ""
                )
        end
        local function editable()
            local reason = app.Model:UnusedReason(f.Path)
            assert(not reason, reason)
        end
        app:BindTooltip(scope, label, f.Path, help)
        W.Frame(scope, row, {
            Position = UDim2.fromScale(0.45, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Border
        })
        local value = W.Frame(scope, row, { Position = UDim2.new(0.45, 4, 0, 2), Size = UDim2.new(0.55, -30, 0, 24) })
        local reset = W.Button(
            scope,
            row,
            "",
            guarded(function()
                editable()
                local required = f.Path == "Path.Points"
                    or f.Path == "Orbit.Radius"
                    or f.Path == "Wobble.Amplitude"
                    or f.Path == "Flipbook.FrameSize"
                    or f.Path == "Flipbook.Columns"
                    or f.Path == "Flipbook.Frames"
                app.Model:Set(
                    f.Path,
                    if required then S.Clone((f.Group :: { Default: { [string]: unknown } }).Default[f.Name]) else nil
                )
            end),
            {
                Name = "Reset_" .. f.Path,
                Position = UDim2.new(1, -24, 0, 2),
                Size = UDim2.fromOffset(22, 24),
                BackgroundTransparency = 1
            }
        )
        W.Icon(scope, reset, "Replay", C.Muted, { Size = UDim2.fromOffset(12, 12) })
        app:BindTooltip(scope, reset, "Reset " .. f.Name, "Restore the default value for this property.")
        local function get()
            return S.Get(app.Model.Config, f.Path)
        end
        local function set(v)
            editable()
            app.Model:Set(f.Path, v)
        end
        local function number(
            parent: Instance,
            getter: () -> number,
            setter: (number) -> (),
            props: { [string]: unknown }?,
            component: string?
        )
            local options: { [string]: unknown } = table.clone(f) :: { [string]: unknown }
            options.NoButtons = true
            options.Mixed = function()
                return app.Model:IsMixed(f.Path, component)
            end
            return W.Number(scope, parent, app, getter, setter, props or { Size = UDim2.fromScale(1, 1) }, options)
        end
        local subrows: { GuiObject } = {}
        local expandable = f.Kind == "vec2" or f.Kind == "udim2" or f.Kind == "range" or f.Kind == "canvas"
        local details: Frame? = nil
        local function detail(name: string, getter: () -> number, setter: (number) -> (), component: string?)
            local child = W.Frame(scope, details, {
                Name = "Detail_" .. f.Path .. "_" .. name,
                Size = UDim2.new(1, 0, 0, 28),
                LayoutOrder = #subrows + 1
            })
            W.Text(scope, child, name, {
                Position = UDim2.fromOffset(20, 0),
                Size = UDim2.new(0.45, -22, 1, 0),
                TextColor3 = C.Muted,
                TextSize = 11
            })
            local input = number(child, getter, setter, {
                Position = UDim2.new(0.45, 4, 0, 2),
                Size = UDim2.new(0.55, -30, 1, -4)
            }, component)
            table.insert(subrows, child)
            return input
        end
        if f.Kind == "readonly" then
            reset.Visible = false
            local text = W.Text(scope, value, "", {
                Name = "ImageDimensions",
                Size = UDim2.fromScale(1, 1),
                TextSize = 11,
                TextColor3 = C.Muted,
                TextTruncate = Enum.TextTruncate.AtEnd
            })
            app:BindTooltip(scope, text, "Image Dimensions", function()
                return text.Text .. "\n\n" .. TextureInfo.Help
            end)
            local setup = W.Button(scope, row, "", function()
                app:OpenTextureSetup()
            end, {
                Name = "OpenTextureSetup",
                Position = UDim2.new(1, -24, 0, 2),
                Size = UDim2.fromOffset(22, 24),
                BackgroundTransparency = 1
            })
            W.Icon(scope, setup, "Options", C.Text, { Size = UDim2.fromOffset(14, 14) })
            app:BindTooltip(
                scope,
                setup,
                "Texture Setup",
                "Assign manual image dimensions, edit flipbook frames, and inspect the live animation or raw texture grid. Values are saved by texture ID for reuse across projects."
            )
            local watch = app.TextureInfo:Watch(scope, function(info)
                text.Text = (TextureInfo.Label :: ({ Size: Vector2?, Status: string }) -> string)(info)
            end)
            W.Watch(scope, app.Revision, function()
                local config = app.Model.Config
                local first = nil
                local unique = {}
                local count = 0
                for _, image in config.Textures or {} do
                    local id = TextureInfo.Normalize(image)
                    if id ~= "" and not unique[id] then
                        unique[id] = true
                        count += 1
                        first = id
                    end
                end
                if count > 1 then
                    watch("")
                    text.Text = "Pool: " .. count .. " images"
                else
                    watch(first or S.Get(config, "Texture"))
                end
            end)
        elseif f.Kind == "canvas" then
            local function previewSize()
                return Vector2.new(app.Preview.Settings.Width, app.Preview.Settings.Height)
            end
            W.Dropdown(scope, value, app, function()
                return if app.Model:IsMixed(f.Path) then "Multiple values" else if get() then "Locked" else "Parent"
            end, function(mode)
                app.Model:SetCanvasSize(if mode == "Locked" then previewSize() else nil)
            end, { "Parent", "Locked" }, { Name = "LayerAspectMode" }, function()
                return not app.Model:IsLocked()
            end)
            details = W.Frame(scope, row, {
                Name = "LayerCanvasDimensions",
                Position = UDim2.fromOffset(0, 28),
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y
            })
            W.List(scope, details, 0)
            for index, name in { "Width", "Height" } do
                local input = detail("Design " .. name:lower(), function()
                    local size = get() or previewSize()
                    return if index == 1 then size.X else size.Y
                end, function(n)
                    app.Model:Update("CanvasSize", function(size)
                        size = size or previewSize()
                        return if index == 1 then Vector2.new(n, size.Y) else Vector2.new(size.X, n)
                    end, "canvas")
                end, if index == 1 then "X" else "Y")
                local box = input:FindFirstChildOfClass("TextBox")
                box.Name = "LayerCanvas" .. name
                app:BindTooltip(
                    scope,
                    box,
                    "Design " .. name:lower(),
                    "Saved pixel dimension for this layer only, from 32 to 4096. Positions and sizes are evaluated in this design space before uniform fitting. The bottom canvas controls resize the preview parent instead. Supports Studio undo."
                )
            end
            local capture = W.Frame(scope, details, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 3 })
            table.insert(subrows, capture)
            local usePreview = W.Button(
                scope,
                capture,
                "Use preview size",
                guarded(function()
                    app.Model:SetCanvasSize(previewSize())
                end),
                {
                    Name = "LayerCanvasUsePreview",
                    Position = UDim2.new(0.45, 4, 0, 2),
                    Size = UDim2.new(0.55, -30, 1, -4)
                }
            )
            app:BindTooltip(
                scope,
                usePreview,
                "Use preview size",
                "Copy the bottom canvas width and height into this layer's saved design size. Other layers are unchanged. Supports Studio undo."
            )
            table.insert(geometries, function(h: number)
                local locked = get() ~= nil
                details.Visible = locked
                details.Position = UDim2.fromOffset(0, h)
                for _, child in subrows do
                    child.Size = UDim2.new(1, 0, 0, h)
                end
                row.Size = UDim2.new(1, 0, 0, h * (if locked then #subrows + 1 else 1))
            end)
        elseif expandable then
            details = W.Frame(scope, row, {
                Position = UDim2.fromOffset(0, 28),
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y
            })
            W.List(scope, details, 0)
            local function toggle(parent: Instance, key: string, name: string)
                local button = W.Button(scope, parent, "", function()
                    expanded[key] = not expanded[key]
                    app:RefreshInspector()
                    app:MarkSessionDirty()
                end, { Name = name, Size = UDim2.new(0, 20, 1, 0), BackgroundTransparency = 1 })
                local icon = W.Icon(scope, button, "Chevron", C.Muted, { Size = UDim2.fromOffset(10, 10) })
                app:BindTooltip(scope, button, "Expand " .. key, "Show or hide separate component inputs.")
                return icon
            end
            local arrow =
                toggle(value, f.Path, (if f.Kind == "range" then "ExpandRange_" else "ExpandValue_") .. f.Path)
            local function typed(
                parent: Instance,
                kind: string,
                getter,
                setter,
                name: string,
                props: { [string]: unknown }?,
                component: string?
            )
                local box
                local function display(): string
                    return if app.Model:IsMixed(f.Path, component)
                        then ""
                        else PropertyInput.Format(kind, getter(), W.ReadoutNumber)
                end
                local p: { [string]: unknown } = table.clone(props or {})
                p.Name = name
                p.PlaceholderText = PropertyInput.Hints[kind]
                box = W.ClippedBox(scope, parent, "", function(text: string)
                    if text == display() then
                        return
                    end
                    app:Try(function()
                        setter(PropertyInput.Parse(kind, text))
                    end)
                    box.Text = display()
                end, p)
                W.Watch(scope, app.Revision, function()
                    box.PlaceholderText = if app.Model:IsMixed(f.Path, component)
                        then "Multiple values"
                        else PropertyInput.Hints[kind]
                    if not box:IsFocused() then
                        box.Text = display()
                    end
                end)
                app:BindTooltip(
                    scope,
                    box,
                    f.Path,
                    "Type "
                        .. PropertyInput.Hints[kind]
                        .. ". Negative numbers, decimals and scientific notation are supported. Invalid input keeps the previous value. Supports Studio undo."
                )
                return box
            end
            typed(value, f.Kind, get, set, (if f.Kind == "range" then "RangeValue_" else "CompoundValue_") .. f.Path, {
                Position = UDim2.fromOffset(24, 0),
                Size = UDim2.new(1, -24, 1, 0)
            })
            local nested: { { Key: string, Icon: TextLabel, Rows: { GuiObject } } } = {}
            if f.Kind == "range" then
                for _, key in { "Min", "Max" } do
                    detail(key, function()
                        return S.Component(get(), key)
                    end, function(n)
                        editable()
                        app.Model:SetComponent(f.Path, key, n)
                    end, key)
                end
            elseif f.Kind == "vec2" then
                for _, axis in { "X", "Y" } do
                    detail(axis, function()
                        return get()[axis]
                    end, function(n)
                        editable()
                        app.Model:SetComponent(f.Path, axis, n)
                    end, axis)
                end
            else
                for _, axis in { "X", "Y" } do
                    local child = W.Frame(scope, details, {
                        Name = "Detail_" .. f.Path .. "_" .. axis,
                        Size = UDim2.new(1, 0, 0, 28),
                        LayoutOrder = #subrows + 1
                    })
                    table.insert(subrows, child)
                    W.Text(scope, child, axis, {
                        Position = UDim2.fromOffset(20, 0),
                        Size = UDim2.new(0.45, -22, 1, 0),
                        TextColor3 = C.Muted,
                        TextSize = 11
                    })
                    local container = W.Frame(scope, child, {
                        Position = UDim2.new(0.45, 4, 0, 2),
                        Size = UDim2.new(0.55, -30, 1, -4)
                    })
                    local key = f.Path .. "." .. axis
                    local icon = toggle(container, key, "ExpandUDim_" .. key)
                    typed(
                        container,
                        "udim",
                        function()
                            return get()[axis]
                        end,
                        function(dimension)
                            editable()
                            app.Model:SetComponent(f.Path, axis, dimension)
                        end,
                        "UDimValue_" .. key,
                        { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 1, 0) },
                        axis
                    )
                    local children: { GuiObject } = {}
                    for _, part in { "Scale", "Offset" } do
                        detail(axis .. " " .. part, function()
                            return get()[axis][part]
                        end, function(n)
                            editable()
                            app.Model:SetComponent(f.Path, axis .. "." .. part, n)
                        end, axis .. "." .. part)
                        children[#children + 1] = subrows[#subrows]
                    end
                    nested[#nested + 1] = { Key = key, Icon = icon, Rows = children }
                end
            end
            table.insert(geometries, function(h: number)
                local open = expanded[f.Path] == true
                details.Visible = open
                details.Position = UDim2.fromOffset(0, h)
                arrow.Rotation = if open then 90 else 0
                for _, entry in nested do
                    local visible = expanded[entry.Key] == true
                    entry.Icon.Rotation = if visible then 90 else 0
                    for _, child in entry.Rows do
                        child.Visible = visible
                    end
                end
                local count = 0
                for _, child in subrows do
                    child.Size = UDim2.new(1, 0, 0, h)
                    if child.Visible then
                        count += 1
                    end
                end
                row.Size = UDim2.new(1, 0, 0, h * (if open then count + 1 else 1))
            end)
        elseif f.Kind == "optionalnumber" then
            local box
            box = W.ClippedBox(scope, value, "", function(text: string)
                app:Try(function()
                    text = text:match("^%s*(.-)%s*$") :: string
                    if text == "" then
                        if not app.Model:IsMixed(f.Path) then
                            set(nil)
                        end
                        return
                    end
                    local left, right = text:match("^([%d%.]+)%s*[:/]%s*([%d%.]+)$")
                    local number = if left and right
                        then tonumber(left) :: number / tonumber(right) :: number
                        else tonumber(text)
                    assert(S.Finite(number), "Enter a positive aspect ratio, such as 1, 1.5, or 16:9")
                    set(number)
                end)
            end, {
                Name = "OptionalNumber_" .. f.Path,
                Size = UDim2.new(1, -26, 1, 0),
                PlaceholderText = "None"
            })
            local clear = W.Button(
                scope,
                value,
                "",
                guarded(function()
                    set(nil)
                end),
                { Name = "Clear_" .. f.Path, Position = UDim2.new(1, -22, 0, 0), Size = UDim2.new(0, 22, 1, 0) }
            )
            W.Icon(scope, clear, "Close", C.Muted, { Size = UDim2.fromOffset(12, 12) })
            app:BindTooltip(
                scope,
                clear,
                "Clear Aspect Ratio",
                "Restore unconstrained particle sizing on the selected layers."
            )
            W.Watch(scope, app.Revision, function()
                local mixed = app.Model:IsMixed(f.Path)
                box.PlaceholderText = if mixed then "Multiple values" else "None"
                if not box:IsFocused() then
                    box.Text = if mixed or get() == nil then "" else W.ReadoutNumber(get())
                end
                clear.Visible = mixed or get() ~= nil
            end)
        elseif f.Kind == "number" then
            number(value, get, set)
        elseif f.Kind == "text" then
            local box = W.ClippedBox(scope, value, "", function(text: string)
                app:Try(function()
                    local v = text:match("^%s*(.-)%s*$") :: string
                    if v == "" and app.Model:IsMixed(f.Path) then
                        return
                    end
                    if v:match("^%d+$") then
                        v = "rbxassetid://" .. v
                    end
                    set(v)
                end)
            end, {
                Name = "PropertyText_" .. f.Path,
                Size = UDim2.new(1, if f.Path == "Texture" then -62 else 0, 1, 0)
            })
            if f.Path == "Texture" then
                local browse = W.Button(scope, value, "Browse", function()
                    app:OpenTextures(f)
                end, {
                    Name = "BrowseUsedTextures",
                    Position = UDim2.new(1, -58, 0, 0),
                    Size = UDim2.new(0, 58, 1, 0),
                    TextSize = 11
                })
                app:BindTooltip(
                    scope,
                    browse,
                    "Browse Used Textures",
                    "Choose an image from this draft or a saved project. Saved Flipbook settings and crop origin are copied with the image; multiple setups offer a choice. Includes image pools, dimensions, search and usage details."
                )
            end
            W.Watch(scope, app.Revision, function()
                local mixed = app.Model:IsMixed(f.Path)
                box.PlaceholderText = if mixed then "Multiple values" else ""
                if not box:IsFocused() then
                    box.Text = if mixed then "" else get()
                end
            end)
        elseif f.Kind == "enum" then
            W.Dropdown(
                scope,
                value,
                app,
                function()
                    return if app.Model:IsMixed(f.Path) then "Multiple values" else get()
                end,
                set,
                f.Options,
                { Name = "PropertyDropdown_" .. f.Path },
                function()
                    return not app.Model:IsLocked() and app.Model:UnusedReason(f.Path) == nil
                end
            )
        elseif f.Kind == "bool" then
            local button = W.Button(
                scope,
                value,
                "",
                guarded(function()
                    set(if app.Model:IsMixed(f.Path) then true else not get())
                end),
                { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Left }
            )
            scope:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 6) }
            W.Watch(scope, app.Revision, function()
                button.Text = if app.Model:IsMixed(f.Path) then "Multiple values" else if get() then "On" else "Off"
                W.SetColor(button, "TextColor3", if get() then C.Accent else C.Text)
            end)
        elseif f.Kind == "curve" then
            local constant = number(value, function()
                local v = get()
                return if type(v) == "number" then v else v.Keypoints[1].Value
            end, set, { Size = UDim2.new(1, -50, 1, 0) })
            W.Button(scope, value, "Edit", function()
                app:OpenCurve(f)
            end, { Position = UDim2.new(1, -46, 0, 0), Size = UDim2.new(0, 46, 1, 0) })
            local summary = W.Button(scope, value, "", function()
                app:OpenCurve(f)
            end, { Size = UDim2.new(1, -50, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
            W.Watch(scope, app.Revision, function()
                local v = get()
                local sequence = typeof(v) == "NumberSequence"
                constant.Visible = not sequence
                summary.Visible = sequence
                summary.Text = if app.Model:IsMixed(f.Path)
                    then "Multiple values"
                    else if sequence then #v.Keypoints .. " keys" else ""
            end)
        elseif f.Kind == "optionalcolor" then
            local button = W.Button(scope, value, "", function()
                app:OpenBlend(f)
            end, {
                Name = "EditBlendColor",
                Size = UDim2.new(1, -26, 1, 0),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd
            })
            scope:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 4) }
            local swatch = W.Frame(scope, button, {
                Name = "BlendColorSwatch",
                Position = UDim2.new(0, -23, 0, 4),
                Size = UDim2.new(0, 16, 1, -8),
                BackgroundTransparency = 0
            })
            W.Corner(scope, swatch, 2)
            local clear = W.Button(
                scope,
                value,
                "",
                guarded(function()
                    set(nil)
                end),
                { Name = "ClearBlendColor", Position = UDim2.new(1, -22, 0, 0), Size = UDim2.new(0, 22, 1, 0) }
            )
            W.Icon(scope, clear, "Close", C.Muted, { Size = UDim2.fromOffset(12, 12) })
            app:BindTooltip(
                scope,
                clear,
                "No Blend",
                "Remove Blend Color and use the original gradient colors. Supports Studio undo."
            )
            W.Watch(scope, app.Revision, function()
                local v = get()
                local enabled = typeof(v) == "Color3"
                swatch.Visible = enabled and not app.Model:IsMixed(f.Path)
                clear.Visible = enabled or app.Model:IsMixed(f.Path)
                button.Text = if app.Model:IsMixed(f.Path)
                    then "Multiple values"
                    else if enabled then W.Hex(v) else "None"
                if enabled then
                    swatch.BackgroundColor3 = v
                end
            end)
        elseif f.Kind == "color" then
            local button = W.Button(scope, value, "", function()
                app:OpenCurve(f)
            end, {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd
            })
            scope:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 30) }
            local swatch = W.Frame(scope, button, {
                Position = UDim2.new(0, -25, 0, 4),
                Size = UDim2.new(0, 18, 1, -8),
                BackgroundTransparency = 0
            })
            local gradient = scope:New "UIGradient" { Parent = swatch } :: UIGradient
            W.Watch(scope, app.Revision, function()
                local v = get()
                local sequence = typeof(v) == "ColorSequence"
                swatch.BackgroundColor3 = Color3.new(1, 1, 1)
                gradient.Color = if sequence then v else ColorSequence.new(v :: Color3)
                swatch.Visible = not app.Model:IsMixed(f.Path)
                button.Text = if app.Model:IsMixed(f.Path)
                    then "Multiple values"
                    else if sequence then #v.Keypoints .. " colors" else W.Hex(v)
            end)
        elseif f.Kind == "points" or f.Kind == "textures" then
            local button = W.Button(scope, value, "", function()
                app:OpenList(f)
            end, { Size = UDim2.fromScale(1, 1), TextTruncate = Enum.TextTruncate.AtEnd })
            W.Watch(scope, app.Revision, function()
                local v = get()
                button.Text = if app.Model:IsMixed(f.Path)
                    then "Multiple values"
                    else if v
                        then #v .. (if f.Kind == "points" then " points / Edit" else " images / Edit")
                        else "Add image pool"
            end)
        end
        local textNodes: { { Node: TextLabel | TextButton | TextBox, Alpha: number } }, inputs: { GuiObject } = {}, {}
        for _, node in row:GetDescendants() do
            if node == label then
                continue
            end -- Locked/unused values can still be selected and copied.
            if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
                textNodes[#textNodes + 1] = { Node = node, Alpha = node.TextTransparency or 0 }
            end
            if node:IsA("GuiButton") or node:IsA("TextBox") then
                inputs[#inputs + 1] = node
            end
        end
        local blocker = W.Button(scope, row, "", function() end, {
            Name = "Inactive_" .. f.Path,
            Visible = false,
            Position = UDim2.fromScale(0.45, 0),
            Size = UDim2.fromScale(0.55, 1),
            BackgroundTransparency = 1,
            ZIndex = row.ZIndex + 20,
            AutoButtonColor = false,
            Selectable = false
        })
        app:BindTooltip(scope, blocker, f.Path, help)
        local disabled: boolean? = nil
        table.insert(geometries, function(h: number)
            label.Size = UDim2.new(0.45, -5, 0, h)
            value.Size = UDim2.new(0.55, -30, 0, h - 4)
            reset.Size = UDim2.fromOffset(22, h - 4)
            local unused = app.Model:UnusedReason(f.Path)
            local nextDisabled = f.Kind ~= "readonly" and (unused ~= nil or app.Model:IsLocked())
            blocker.Visible = nextDisabled
            W.SetColor(label, "TextColor3", if nextDisabled then C.Muted else C.Text)
            if disabled ~= nextDisabled then
                disabled = nextDisabled
                for _, entry in textNodes do
                    entry.Node.TextTransparency = if disabled then math.max(entry.Alpha, 0.5) else entry.Alpha
                end
                for _, node in inputs do
                    node.Interactable = not disabled
                    if node:IsA("TextBox") then
                        node.TextEditable = not disabled
                        if disabled and node:IsFocused() then
                            node:ReleaseFocus()
                        end
                    end
                end
            end
            if not expandable then
                row.Size = UDim2.new(1, 0, 0, h)
            end
        end)
        return row
    end
    for order: number, g: Group in S.Groups do
        local section = W.Frame(scope, scroll, {
            Size = UDim2.new(1, 0, 0, 28),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = order
        })
        local header: TextButton = W.Button(scope, section, g.Title, function() end, {
            Name = "Category_" .. g.Name,
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundColor3 = C.Raised,
            Font = Enum.Font.SourceSansBold,
            TextXAlignment = Enum.TextXAlignment.Left
        })
        scope:New "UIPadding" {
            Parent = header,
            PaddingLeft = UDim.new(0, 26),
            PaddingRight = UDim.new(0, if g.Key == "Flipbook" then 142 else 56)
        }
        if g.Key == "Flipbook" then
            local preview = W.Button(scope, section, "Preview", function()
                app:OpenTextureSetup()
            end, {
                Name = "PreviewFlipbook",
                Position = UDim2.new(1, -138, 0, 2),
                Size = UDim2.fromOffset(78, 24),
                TextSize = 11
            })
            app:BindTooltip(
                scope,
                preview,
                "Texture / Flipbook Setup",
                "Inspect the current texture, enter image dimensions, edit its frame grid, and preview the flipbook animation."
            )
        end
        app:BindTooltip(scope, header, g.Title, g.Help)
        local indicator = W.Icon(scope, header, "Chevron", C.Muted, {
            Position = UDim2.new(0, -14, 0.5, 0),
            Size = UDim2.fromOffset(12, 12)
        })
        local contents = W.Frame(scope, section, {
            Position = UDim2.fromOffset(0, 28),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y
        })
        W.List(scope, contents, 1)
        local entry: Section = {
            Group = g,
            Frame = section,
            Header = header,
            Indicator = indicator,
            Contents = contents,
            Rows = {},
            Collapsed = collapsed[g.Name] == true
        }
        table.insert(groups, entry)
        local rowOrder = 0
        for _, f in g.Fields do
            rowOrder += 1
            table.insert(entry.Rows, { Field = f, Frame = fieldRow(contents, f, rowOrder) })
            if f.Path == "Texture" then
                local info = {
                    Name = "ImageDimensions",
                    Label = "Image Dimensions",
                    Path = "ImageDimensions",
                    Kind = "readonly",
                    Help = TextureInfo.Help
                        .. " For a pool of multiple images, view each image's dimensions in the texture browser."
                }
                rowOrder += 1
                table.insert(entry.Rows, { Field = info :: Field, Frame = fieldRow(contents, info :: Field, rowOrder) })
            end
        end
        table.insert(
            scope,
            header.Activated:Connect(function()
                entry.Collapsed = not entry.Collapsed
                app:RefreshInspector()
                app:MarkSessionDirty()
            end)
        )
        if g.Key then
            local toggle = W.Button(
                scope,
                section,
                "",
                guarded(function()
                    local all = true
                    for _, layer in app.Model:SelectedLayers() do
                        if not layer.Config[g.Key] then
                            all = false
                        end
                    end
                    app.Model:Transform(
                        function(config)
                            if all then
                                config[g.Key] = nil
                            elseif not config[g.Key] then
                                config[g.Key] = S.GroupDefaults(config, g)
                            end
                            return config
                        end,
                        nil,
                        if all then "Remove " .. g.Title .. " from layers" else "Add " .. g.Title .. " to layers"
                    )
                end),
                { Position = UDim2.new(1, -54, 0, 2), Size = UDim2.fromOffset(50, 24), TextSize = 11 }
            )
            entry.Toggle = toggle
            app:BindTooltip(
                scope,
                toggle,
                g.Title,
                (g.Help :: string) .. " Add or remove this group on the selected layer. Undo restores removed settings."
            )
        end
    end
    function app:RefreshInspector()
        local h = W.RowHeight(self)
        local query = search.Text:lower()
        local layer = self.Model:Selected()
        local count = self.Model:SelectionCount()
        scroll.Visible = count > 0
        emptySelection.Visible = count == 0
        local openSections: { [string]: boolean } = {}
        if document ~= self.Model.DocumentId then
            document = self.Model.DocumentId
            table.clear(selected)
            anchor = nil
        end
        table.clear(visiblePaths)
        local visible: { [string]: boolean } = {}
        title.Text = if count == 0
            then "Properties"
            else "Properties / " .. (if count > 1
                then count .. " layers"
                else ((layer :: Layer).Name or "Particles") :: string) .. (if self.Model:IsLocked()
                then " (Locked)"
                else "")
        for _, update in geometries do
            update(h)
        end
        for _, entry in groups do
            local g = entry.Group
            local enabled = count > 0
            local some = false
            local matches = 0
            if g.Key then
                for _, selectedLayer in self.Model:SelectedLayers() do
                    if selectedLayer.Config[g.Key] == nil then
                        enabled = false
                    else
                        some = true
                    end
                end
            end
            for _, r in entry.Rows do
                local match = query == ""
                    or (r.Field.Path .. " " .. r.Field.Help .. " " .. g.Name):lower():find(query, 1, true) ~= nil
                r.Frame.Visible = match
                if match then
                    matches += 1
                end
            end
            entry.Frame.Visible = matches > 0
            entry.Contents.Visible = enabled and (not entry.Collapsed or query ~= "")
            openSections[g.Name] = count > 0 and entry.Frame.Visible and entry.Contents.Visible
            entry.Frame.AutomaticSize = if entry.Contents.Visible then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
            entry.Indicator.Rotation = if entry.Contents.Visible then 90 else 0
            entry.Frame.Size = UDim2.new(1, 0, 0, h)
            entry.Header.Size = UDim2.new(1, 0, 0, h)
            entry.Contents.Position = UDim2.fromOffset(0, h + 1)
            if entry.Toggle then
                entry.Toggle.Text = if enabled then "On" else if some then "Some +" else "Add"
                entry.Toggle.Interactable = not self.Model:IsLocked()
                W.SetColor(entry.Toggle, "TextColor3", if enabled then C.Accent else C.Muted)
                entry.Toggle.Size = UDim2.fromOffset(50, h - 4)
            end
            if openSections[g.Name] then
                for _, r in entry.Rows do
                    if r.Frame.Visible and r.Field.Kind ~= "readonly" then
                        visiblePaths[#visiblePaths + 1] = r.Field.Path
                        visible[r.Field.Path] = true
                    end
                end
            end
        end
        for path in selected do
            if not visible[path] then
                selected[path] = nil
            end
        end
        if anchor and not visible[anchor] then
            anchor = nil
        end
        self:RefreshPropertySelection()
        self.InspectorOpenSections = openSections
        if self.Preview then
            self.Preview.UpdateGuides()
        end
    end
    function app:GetInspectorSession()
        local result: InspectorSession = {
            Search = search.Text,
            Collapsed = {},
            Expanded = S.Clone(expanded),
            Selected = self:GetSelectedProperties(),
            Anchor = anchor
        }
        for _, entry in groups do
            (result.Collapsed :: { [string]: boolean })[entry.Group.Name] = entry.Collapsed
        end
        return result
    end
    local function clearOnEmpty(event: InputObject)
        if
            event.UserInputType ~= Enum.UserInputType.MouseButton1
            and event.UserInputType ~= Enum.UserInputType.Touch
        then
            return
        end
        if app.ModalScope or app.DropdownScope or app.Hub.Drag or not next(selected) then
            return
        end
        local point = Vector2.new(event.Position.X, event.Position.Y)
        local function contains(gui: Instance)
            return W.Contains(gui, point)
        end
        if not contains(parent) then
            return
        end
        for _, gui in { search, copy, paste, shortcuts, clear } do
            if contains(gui) then
                return
            end
        end
        if
            contains(scroll)
            and point.X >= scroll.AbsolutePosition.X + scroll.AbsoluteSize.X - scroll.ScrollBarThickness - 4
        then
            return
        end
        for _, group in groups do
            if contains(group.Header) then
                return
            end
            for _, row in group.Rows do
                if contains(row.Frame) then
                    return
                end
            end
        end
        app:ClearPropertySelection()
    end
    table.insert(scope, parent.InputBegan:Connect(clearOnEmpty))
    table.insert(scope, scroll.InputBegan:Connect(clearOnEmpty))
    table.insert(
        scope,
        search:GetPropertyChangedSignal("Text"):Connect(function()
            app:RefreshInspector()
            app:MarkSessionDirty()
        end)
    )
    W.Watch(scope, app.Revision, function()
        app:RefreshInspector()
    end)
    return scroll
end
