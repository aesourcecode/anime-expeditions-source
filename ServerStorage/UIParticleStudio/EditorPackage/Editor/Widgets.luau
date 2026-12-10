local Fusion = require(script.Parent.Dependencies).Fusion
export type Scope = typeof(Fusion.scoped({
    Computed = Fusion.Computed,
    New = Fusion.New,
    Observer = Fusion.Observer,
    Value = Fusion.Value
}))
type Bindings = { [string]: string }
type Entry = { Theme: Theme?, Bindings: Bindings }
type Palette = { [string]: Color3 }
type NumberOptions = {
    Integer: boolean?,
    Max: number?,
    Min: number?,
    Mixed: (() -> boolean)?,
    NoButtons: boolean?,
    Step: number?
}
type Props = {
    AnchorPoint: Vector2?,
    Filled: boolean?,
    Font: Enum.Font?,
    LayoutOrder: number?,
    LeadingIcon: string?,
    Name: string?,
    Position: UDim2?,
    Size: UDim2?,
    TextSize: number?,
    Unit: string?,
    [string | typeof(Fusion.Children)]: unknown
}
type SliderOptions = {
    Format: ((number) -> string)?,
    Help: string?,
    InputName: string?,
    Label: string?,
    Max: number,
    Min: number,
    Step: number?,
    Unit: string?,
    ValueScale: number?
}
type TextObject = TextLabel | TextButton | TextBox
type Theme = {
    Size: number,
    Items: { [TextObject]: number },
    Properties: { [Instance]: Bindings },
    Palette: Palette,
    App: App
}
type Token = { read Role: string }
type Input = {
    InputBegan: RBXScriptSignal,
    InputChanged: RBXScriptSignal,
    InputEnded: RBXScriptSignal,
    IsKeyDown: (self: Input, key: Enum.KeyCode) -> boolean,
    WindowFocusReleased: RBXScriptSignal?
}
type Drag = {
    Finish: ((boolean) -> ())?,
    Input: InputObject,
    Move: (Vector2) -> (),
    Owner: GuiObject,
    Type: Enum.UserInputType
}
type Hub = {
    Drag: Drag?,
    End: (self: Hub, deferFinish: boolean?, cancelled: boolean?) -> (),
    FocusLost: RBXScriptSignal?,
    Input: Input,
    IsKeyDown: (self: Hub, key: Enum.KeyCode) -> boolean,
    OnDragEnded: (() -> ())?,
    Position: Vector2,
    ShiftDown: boolean,
    Start: (self: Hub, event: InputObject, move: (Vector2) -> (), finish: ((boolean) -> ())?, owner: GuiObject) -> ()
}
type DragOptions = { EditorOnly: boolean?, Finish: ((boolean) -> ())?, Threshold: number? }
type SnapSettings = {
    OffsetSnap: number?,
    PixelSnap: number?,
    RotationSnap: number?,
    ScaleSnap: number?,
    ShiftMultiplier: number?,
    ShiftRotationSnap: number?,
    TimelineSnap: number?,
    ZoomSnap: number?
}
type SnapKey = "OffsetSnap" | "PixelSnap" | "RotationSnap" | "ScaleSnap" | "TimelineSnap" | "ZoomSnap"
type Model = {
    Begin: (self: Model) -> (),
    Finish: (self: Model) -> (),
    Transaction: unknown
}
type App = {
    Alive: boolean,
    BindTooltip: (self: App, owner: Scope, gui: GuiObject, name: string, help: string | (() -> string)) -> (),
    CloseDropdown: (self: App) -> (),
    Desktop: GuiObject?,
    DropdownAnchor: GuiObject?,
    DropdownScope: Scope?,
    HideDragReadout: (self: App) -> (),
    HideTooltip: (self: App) -> (),
    Hub: Hub,
    MarkSessionDirty: (self: App) -> (),
    ModalScope: Scope?,
    Model: Model,
    Preview: { Settings: SnapSettings }?,
    RestoringHistory: boolean?,
    Revision: unknown,
    Scale: (self: App) -> number,
    SetTextSize: (self: App, value: number) -> (),
    SetTheme: (self: App, value: string) -> (),
    ShowDragReadout: (self: App, name: string, text: string) -> (),
    ShowDropdown: (
        self: App,
        anchor: GuiObject,
        options: { string },
        current: string,
        choose: (string) -> (),
        requestedWidth: number?
    ) -> (),
    Status: (self: App, message: string, isError: boolean?) -> (),
    TextSize: number?,
    ThemeName: string?,
    TickTooltip: (self: App, dt: number) -> (),
    Touch: (self: App) -> (),
    Try: (self: App, callback: () -> ()) -> boolean
}
local W: any = {}
W.Metrics = table.freeze({
    ControlRadius = 4,
    PanelRadius = 6,
    ModalRadius = 8,
    PanelGap = 20,
    OuterInset = 12,
    ScrollLeft = 4,
    ScrollRight = 12,
    ScrollTop = 4,
    ScrollBottom = 8
})
W.ThemeNames = { "Studio Dark", "Midnight", "Graphite", "Nord", "Amethyst" }
local palettes: { [string]: Palette } = {
    ["Studio Dark"] = {
        Background = Color3.fromRGB(24, 24, 24),
        Panel = Color3.fromRGB(37, 37, 37),
        Raised = Color3.fromRGB(49, 49, 49),
        Border = Color3.fromRGB(68, 68, 68),
        Text = Color3.fromRGB(238, 238, 238),
        Muted = Color3.fromRGB(190, 190, 190),
        Accent = Color3.fromRGB(0, 162, 255),
        Blue = Color3.fromRGB(116, 204, 255),
        Error = Color3.fromRGB(255, 134, 134),
        Input = Color3.fromRGB(18, 18, 18),
        InputBorder = Color3.fromRGB(94, 94, 94),
        InputHover = Color3.fromRGB(145, 145, 145)
    },
    Midnight = {
        Background = Color3.fromRGB(13, 17, 25),
        Panel = Color3.fromRGB(21, 27, 38),
        Raised = Color3.fromRGB(29, 37, 51),
        Border = Color3.fromRGB(48, 59, 76),
        Text = Color3.fromRGB(233, 239, 248),
        Muted = Color3.fromRGB(166, 181, 203),
        Accent = Color3.fromRGB(247, 195, 105),
        Blue = Color3.fromRGB(105, 185, 247),
        Error = Color3.fromRGB(255, 134, 143),
        Input = Color3.fromRGB(9, 13, 21),
        InputBorder = Color3.fromRGB(78, 95, 119),
        InputHover = Color3.fromRGB(136, 157, 186)
    },
    Graphite = {
        Background = Color3.fromRGB(17, 18, 20),
        Panel = Color3.fromRGB(27, 29, 32),
        Raised = Color3.fromRGB(39, 42, 46),
        Border = Color3.fromRGB(61, 65, 71),
        Text = Color3.fromRGB(237, 240, 244),
        Muted = Color3.fromRGB(180, 188, 197),
        Accent = Color3.fromRGB(135, 207, 177),
        Blue = Color3.fromRGB(132, 177, 241),
        Error = Color3.fromRGB(255, 140, 140),
        Input = Color3.fromRGB(11, 12, 14),
        InputBorder = Color3.fromRGB(85, 93, 101),
        InputHover = Color3.fromRGB(142, 158, 170)
    },
    Nord = {
        Background = Color3.fromRGB(27, 32, 41),
        Panel = Color3.fromRGB(35, 42, 54),
        Raised = Color3.fromRGB(46, 55, 69),
        Border = Color3.fromRGB(65, 77, 94),
        Text = Color3.fromRGB(236, 239, 244),
        Muted = Color3.fromRGB(184, 197, 212),
        Accent = Color3.fromRGB(136, 192, 208),
        Blue = Color3.fromRGB(180, 166, 228),
        Error = Color3.fromRGB(235, 143, 156),
        Input = Color3.fromRGB(21, 26, 34),
        InputBorder = Color3.fromRGB(94, 111, 132),
        InputHover = Color3.fromRGB(145, 169, 189)
    },
    Amethyst = {
        Background = Color3.fromRGB(23, 19, 30),
        Panel = Color3.fromRGB(33, 27, 43),
        Raised = Color3.fromRGB(47, 38, 60),
        Border = Color3.fromRGB(70, 57, 85),
        Text = Color3.fromRGB(244, 236, 250),
        Muted = Color3.fromRGB(196, 179, 209),
        Accent = Color3.fromRGB(196, 156, 246),
        Blue = Color3.fromRGB(120, 198, 211),
        Error = Color3.fromRGB(255, 143, 157),
        Input = Color3.fromRGB(17, 13, 23),
        InputBorder = Color3.fromRGB(107, 88, 125),
        InputHover = Color3.fromRGB(161, 137, 184)
    }
}
-- Semantic tokens avoid confusing custom sprite/canvas colors with theme colors. All
-- bindings are owned by widget scopes, and themes are isolated per editor.
local roles: { [unknown]: string } = {}
W.Colors = {}
for role in palettes["Studio Dark"] do
    local token = table.freeze({ Role = role })
    roles[token] = role
    W.Colors[role] = token
end
local C = W.Colors
local themes: { [Instance]: Theme }, styles: { [Instance]: Entry } = {}, {}
local function themeOf(gui: Instance?): Theme?
    while gui do
        if themes[gui] then
            return themes[gui]
        end
        gui = gui.Parent
    end
    return nil
end
local function paletteFor(name: string): Palette
    -- Stable workspace, panel, and input roles: native InputFieldBackground can be much
    -- brighter than Studio's workspace and is not a canvas color.
    return table.clone(assert(palettes[name], "Unknown editor theme"))
end
local function resolve(value: unknown, theme: Theme?): unknown
    local role = roles[value]
    return if role then (if theme then theme.Palette else palettes["Studio Dark"])[role] else value
end
local function styled(scope: Scope, parent: Instance?, class: string, properties: Props): Instance
    local theme = themeOf(parent)
    local bindings: Bindings = {}
    for key, value in properties do
        local role = roles[value]
        if role then
            bindings[key :: string] = role
            properties[key] = resolve(value, theme)
        end
    end
    local object = scope:New(class)(properties)
    local entry = { Theme = theme, Bindings = bindings }
    styles[object] = entry
    if theme then
        theme.Properties[object] = bindings
    end
    table.insert(scope, function()
        if entry.Theme then
            entry.Theme.Properties[object] = nil
        end
        styles[object] = nil
    end)
    return object
end
function W.SetColor(object: Instance, property: string, value: Token)
    local entry = styles[object]
    assert(entry, "Theme colors require a scoped Widgets instance")
    entry.Bindings[property] = roles[value]
    local properties = (object :: unknown) :: { [string]: Color3 }
    properties[property] = resolve(value, entry.Theme) :: Color3
end
function W.ResolveColor(gui: Instance?, value: Color3 | Token): Color3
    return resolve(value, themeOf(gui)) :: Color3
end
function W.Stroke(scope: Scope, parent: Instance?, props: Props?)
    local p: Props = { Parent = parent, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
    for key, value in props or {} do
        p[key] = value
    end
    return styled(scope, parent, "UIStroke", p)
end
local function textStyle<T>(
    scope: Scope,
    parent: Instance?,
    instance: T & TextObject,
    requested: number,
    font: Enum.Font
): T & TextObject
    local theme = themeOf(parent)
    if font ~= Enum.Font.Code then
        instance.Font = if font == Enum.Font.SourceSansBold
            then Enum.Font.SourceSansBold
            else if font == Enum.Font.SourceSansSemibold
                then Enum.Font.SourceSansSemibold
                else Enum.Font.SourceSans
    end
    if theme then
        local adjustment = (requested - 12) * 0.5
        theme.Items[instance] = adjustment
        instance.TextSize = theme.Size + adjustment
        table.insert(scope, function()
            theme.Items[instance] = nil
        end)
    end
    return instance
end
function W.InstallTypography(scope: Scope, desktop: GuiObject, app: App, size: number | string, name: string): ()
    local requested = tonumber(size) or 15
    if requested ~= requested then
        requested = 15
    end
    name = if palettes[name] then name else "Studio Dark"
    local theme: Theme = {
        Size = math.round(math.clamp(requested, 13, 20)),
        Items = {},
        Properties = {},
        Palette = paletteFor(name),
        App = app
    }
    local root = desktop.Parent :: Instance
    themes[desktop] = theme
    themes[root] = theme
    app.TextSize = theme.Size
    app.ThemeName = name
    app.Desktop = desktop
    -- The root is created just before appearance is installed.
    for _, object in { root, desktop } do
        local entry = styles[object]
        if entry then
            entry.Theme = theme
            theme.Properties[object] = entry.Bindings
        end
    end
    local function repaint()
        for object, bindings in theme.Properties do
            local properties = (object :: unknown) :: { [string]: Color3 }
            for property, role in bindings do
                properties[property] = theme.Palette[role]
            end
        end
    end
    repaint()
    function app:SetTheme(value)
        assert(palettes[value], "Unknown editor theme")
        self.ThemeName = value
        theme.Palette = paletteFor(value)
        repaint()
        self:Touch()
    end
    function app:SetTextSize(value)
        assert(type(value) == "number" and value == value and value >= 13 and value <= 20, "Text size must be 13..20")
        theme.Size = math.round(value)
        self.TextSize = theme.Size
        for object, adjustment in theme.Items do
            object.TextSize = theme.Size + adjustment
        end
        if self.HideTooltip then
            self:HideTooltip()
        end
        if self.CloseDropdown then
            self:CloseDropdown()
        end
        self:Touch()
    end
    table.insert(scope, function()
        themes[desktop] = nil
        themes[root] = nil
        table.clear(theme.Items)
        table.clear(theme.Properties)
    end)
end
function W.RowHeight(app: App): number
    return math.max(28, math.ceil((app.TextSize or 15) * 1.7))
end
function W.ControlHeight(app: App): number
    return math.max(26, math.ceil((app.TextSize or 15) + 10))
end
function W.Corner(scope: Scope, parent: Instance?, radius: number?)
    return scope:New "UICorner" { Parent = parent, CornerRadius = UDim.new(0, radius or W.Metrics.PanelRadius) }
end
function W.Frame(scope: Scope, parent: GuiObject?, props: Props?): Frame
    local p: Props = {
        Parent = parent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = if parent then parent.ZIndex + 1 else 1
    }
    for k, v in props or {} do
        p[k] = v
    end
    return styled(scope, parent, "Frame", p) :: Frame
end
-- Roblox's AtEnd truncates whole words. Keep the longest fitting UTF-8 prefix instead.
-- Recompute only for text/width/font changes, never each frame.
local fullTexts: { [TextLabel | TextButton | TextBox]: string } = setmetatable({}, { __mode = "k" })
function W.FullText(gui: TextLabel | TextButton | TextBox): string
    return fullTexts[gui] or gui.Text
end
function W.CharacterTruncate<T>(scope: Scope, gui: T & TextObject): T & TextObject
    local full = gui.Text
    local display = full
    local writing = false
    local cached: string? = nil
    local results: { [string]: string } = {}
    local recent: { string } = {}
    local layoutKey: string? = nil
    gui.TextTruncate = Enum.TextTruncate.None
    fullTexts[gui] = full
    table.insert(scope, function()
        fullTexts[gui] = nil
    end)
    local function refresh()
        if writing then
            return
        end
        -- Layout/font signals can arrive before a deferred Text signal. Capture the
        -- latest assigned value before restoring or truncating the display.
        if gui.Text ~= display then
            full = gui.Text
            fullTexts[gui] = full
        end
        local width = math.max(0, gui.AbsoluteSize.X)
        -- GetTextSize uses unscaled font pixels. Account for the editor UIScale.
        local theme = themeOf(gui)
        local scale = if theme then math.max(theme.App:Scale(), 0.001) else 1
        width = width / scale
        local padding = gui:FindFirstChildOfClass("UIPadding")
        if padding then
            width = math.max(
                0,
                width * (1 - padding.PaddingLeft.Scale - padding.PaddingRight.Scale)
                    - padding.PaddingLeft.Offset
                    - padding.PaddingRight.Offset
            )
        end
        local layout = tostring(width)
            .. "/"
            .. gui.TextSize
            .. "/"
            .. tostring(gui.Font)
            .. "/"
            .. tostring(gui.RichText)
        if layout ~= layoutKey then
            layoutKey = layout
            table.clear(results)
            table.clear(recent)
        end
        local signature = full .. "/" .. layout
        if cached ~= signature then
            cached = signature
            display = full
            local saved = results[full]
            if saved ~= nil then
                display = saved
            elseif width > 0 and full ~= "" and not gui.RichText then
                local service = game:GetService("TextService")
                local function fits(value)
                    return service:GetTextSize(value, gui.TextSize, gui.Font, Vector2.new(100000, 1000)).X <= width
                end
                if not fits(full) then
                    local length = utf8.len(full)
                    if length then
                        local low, high = 0, length
                        while low < high do
                            local mid = math.ceil((low + high) / 2)
                            local prefix = full:sub(1, (utf8.offset(full, mid + 1) or #full + 1) - 1)
                            if fits(prefix .. "...") then
                                low = mid
                            else
                                high = mid - 1
                            end
                        end
                        display = if fits("...")
                            then full:sub(1, (utf8.offset(full, low + 1) or #full + 1) - 1) .. "..."
                            else ""
                    end
                end
            end
            if saved == nil then
                if #recent >= 64 then
                    results[table.remove(recent, 1) :: string] = nil
                end
                recent[#recent + 1] = full
                results[full] = display
            end
        end
        if gui.Text ~= display then
            writing = true
            gui.Text = display
            writing = false
        end
    end
    table.insert(scope, gui:GetPropertyChangedSignal("Text"):Connect(refresh))
    for _, property in { "AbsoluteSize", "TextSize", "Font", "RichText" } do
        table.insert(scope, gui:GetPropertyChangedSignal(property):Connect(refresh))
    end
    table.insert(scope, gui.ChildAdded:Connect(refresh))
    refresh()
    return gui
end
function W.Text(scope: Scope, parent: GuiObject, text: string, props: Props?): TextLabel
    local p: Props = {
        Parent = parent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = text,
        Font = Enum.Font.SourceSans,
        TextSize = 13,
        TextColor3 = C.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 22),
        ZIndex = parent.ZIndex + 1,
        RichText = false
    }
    for k, v in props or {} do
        p[k] = v
    end
    local result = textStyle(
        scope,
        parent,
        styled(scope, parent, "TextLabel", p) :: TextLabel,
        p.TextSize :: number,
        p.Font :: Enum.Font
    )
    if p.TextTruncate == Enum.TextTruncate.AtEnd then
        W.CharacterTruncate(scope, result)
    end
    return result
end
function W.Button(
    scope: Scope,
    parent: GuiObject,
    text: string,
    action: (InputObject?, number?) -> (),
    props: Props?
): TextButton
    local p: Props = {
        Parent = parent,
        BackgroundColor3 = C.Raised,
        BorderSizePixel = 0,
        Text = text,
        Font = Enum.Font.SourceSansSemibold,
        TextSize = 12,
        TextColor3 = C.Text,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.fromOffset(80, 28),
        AutoButtonColor = true,
        ZIndex = parent.ZIndex + 1,
        [Fusion.OnEvent("Activated")] = action
    }
    for k, v in props or {} do
        p[k] = v
    end
    local result = styled(scope, parent, "TextButton", p) :: TextButton
    W.Corner(scope, result, W.Metrics.ControlRadius)
    textStyle(scope, parent, result, p.TextSize :: number, p.Font :: Enum.Font)
    if p.TextTruncate == Enum.TextTruncate.AtEnd then
        W.CharacterTruncate(scope, result)
    end
    return result
end
function W.Box(scope: Scope, parent: GuiObject, text: string, commit: ((string) -> ())?, props: Props?): TextBox
    local box: TextBox
    local p: Props = {
        Parent = parent,
        BackgroundColor3 = C.Input,
        BorderSizePixel = 0,
        Text = text,
        ClearTextOnFocus = false,
        Font = Enum.Font.SourceSans,
        TextSize = 12,
        TextColor3 = C.Text,
        PlaceholderColor3 = C.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false,
        MultiLine = false,
        Size = UDim2.new(1, 0, 0, 30),
        ZIndex = parent.ZIndex + 1,
        [Fusion.OnEvent("FocusLost")] = function()
            local theme = themeOf(parent)
            if commit and not (theme and theme.App.RestoringHistory) then
                commit(box.Text)
            end
        end
    }
    for k, v in props or {} do
        if k ~= "Unit" and k ~= "LeadingIcon" then
            p[k] = v
        end
    end
    box = textStyle(
        scope,
        parent,
        styled(scope, parent, "TextBox", p) :: TextBox,
        p.TextSize :: number,
        p.Font :: Enum.Font
    )
    W.Corner(scope, box, W.Metrics.ControlRadius)
    local padding = scope:New "UIPadding" {
        Parent = box,
        PaddingLeft = UDim.new(0, if props and props.LeadingIcon then 28 else 7),
        PaddingRight = UDim.new(0, 7),
        PaddingTop = UDim.new(0, 0),
        PaddingBottom = UDim.new(0, 0)
    } :: UIPadding
    local border = W.Stroke(scope, box, {
        Name = "InputBorder",
        Color = C.InputBorder,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    })
    local hovered = false
    local function decorate()
        W.SetColor(
            border,
            "Color",
            if box:IsFocused() then C.Accent else if hovered then C.InputHover else C.InputBorder
        )
    end
    table.insert(
        scope,
        box.MouseEnter:Connect(function()
            hovered = true
            decorate()
        end)
    )
    table.insert(
        scope,
        box.MouseLeave:Connect(function()
            hovered = false
            decorate()
        end)
    )
    table.insert(scope, box.Focused:Connect(decorate))
    table.insert(scope, box.FocusLost:Connect(decorate))
    if props and props.LeadingIcon then
        W.Icon(scope, box, props.LeadingIcon, C.Muted, {
            Name = "SearchIcon",
            Position = UDim2.new(0, -15, 0.5, 0),
            Size = UDim2.fromOffset(15, 15)
        })
    end
    if props and props.Unit then
        local unit: TextLabel = W.Text(scope, box, props.Unit, {
            Name = "InputUnit",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(1, 3, 0.5, 0),
            TextSize = p.TextSize,
            TextColor3 = C.Muted
        })
        local function layoutUnit()
            local width = math.ceil(game:GetService("TextService"):GetTextSize(
                props.Unit,
                unit.TextSize,
                unit.Font,
                Vector2.new(1000, 1000)
            ).X)
            unit.Size = UDim2.new(0, width, 1, 0)
            padding.PaddingRight = UDim.new(0, width + 11)
        end
        table.insert(scope, unit:GetPropertyChangedSignal("TextSize"):Connect(layoutUnit))
        layoutUnit()
    end
    return box
end
function W.SearchBox(scope: Scope, parent: GuiObject, text: string, props: Props?): TextBox
    local p: Props = table.clone(props or ({} :: Props))
    p.LeadingIcon = "Search"
    return W.Box(scope, parent, text, nil, p)
end
function W.ClippedBox(scope: Scope, parent: GuiObject, text: string, commit: ((string) -> ())?, props: Props?): TextBox
    local p: Props = table.clone(props or ({} :: Props))
    local at, size, anchor = p.Position or UDim2.new(), p.Size or UDim2.new(1, 0, 0, 30), p.AnchorPoint or Vector2.zero
    -- A clipping ancestor contains the TextBox's own glyphs, including while focused. Two
    -- pixels of outside space retain its centered border stroke.
    local viewport = W.Frame(scope, parent, {
        Name = (p.Name or "TextBox") .. "Clip",
        ClipsDescendants = true,
        Position = UDim2.new(at.X.Scale, at.X.Offset + anchor.X * 4 - 2, at.Y.Scale, at.Y.Offset + anchor.Y * 4 - 2),
        AnchorPoint = anchor,
        Size = UDim2.new(size.X.Scale, size.X.Offset + 4, size.Y.Scale, size.Y.Offset + 4),
        LayoutOrder = p.LayoutOrder or 0
    })
    p.Position = UDim2.fromOffset(2, 2)
    p.Size = UDim2.new(1, -4, 1, -4)
    p.AnchorPoint = Vector2.zero
    p.TextTruncate = Enum.TextTruncate.AtEnd
    local box: TextBox = W.Box(scope, viewport, text, commit, p)
    table.insert(
        scope,
        box.Focused:Connect(function()
            box.TextTruncate = Enum.TextTruncate.None
        end)
    )
    table.insert(
        scope,
        box.FocusLost:Connect(function()
            box.TextTruncate = Enum.TextTruncate.AtEnd
        end)
    )
    return box
end

function W.Scroll(scope: Scope, parent: GuiObject, props: Props?): ScrollingFrame
    local p: Props = {
        Parent = parent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 6,
        VerticalScrollBarInset = Enum.ScrollBarInset.Always,
        ScrollBarImageColor3 = C.Border,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = parent.ZIndex + 1
    }
    for k, v in props or {} do
        p[k] = v
    end
    local scroll = styled(scope, parent, "ScrollingFrame", p) :: ScrollingFrame
    -- Space on every edge protects centered strokes and leaves a scrollbar gutter.
    scope:New "UIPadding" {
        Parent = scroll,
        Name = "ScrollPadding",
        PaddingLeft = UDim.new(0, W.Metrics.ScrollLeft),
        PaddingRight = UDim.new(0, W.Metrics.ScrollRight),
        PaddingTop = UDim.new(0, W.Metrics.ScrollTop),
        PaddingBottom = UDim.new(0, W.Metrics.ScrollBottom)
    }
    return scroll
end
function W.List(scope: Scope, parent: Instance, gap: number?)
    return scope:New "UIListLayout" {
        Parent = parent,
        Padding = UDim.new(0, gap or 6),
        SortOrder = Enum.SortOrder.LayoutOrder
    }
end
function W.Line(scope: Scope, parent: GuiObject?, color: (Color3 | Token)?, thickness: number?): Frame
    -- GUI Rotation pivots around the center regardless of AnchorPoint. Both setters place
    -- that center at the midpoint of the endpoints.
    return W.Frame(scope, parent, {
        BackgroundTransparency = 0,
        BackgroundColor3 = color or C.Border,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(1, thickness or 1)
    })
end
function W.SetLine(line: GuiObject, a: Vector2, b: Vector2, thickness: number?): ()
    local d = b - a
    line.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    line.Size = UDim2.fromOffset(d.Magnitude, thickness or 1)
    line.Rotation = math.deg(math.atan2(d.Y, d.X))
end
function W.SetNormalLine(line: GuiObject, a: Vector2, b: Vector2, parent: GuiObject, thickness: number?): ()
    local size = parent.AbsoluteSize
    local d = Vector2.new((b.X - a.X) * size.X, (b.Y - a.Y) * size.Y)
    line.Position = UDim2.fromScale((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    line.Size = UDim2.new(d.Magnitude / math.max(size.X, 1), 0, 0, thickness or 1)
    line.Rotation = math.deg(math.atan2(d.Y, d.X))
end
-- BuilderIcons ligature names from https://voxlenox.github.io/RobloxBuilderIconList/. The
-- font turns each complete name into an icon. Bold rich text selects Filled.
local iconFont = Font.new(
    "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json",
    Enum.FontWeight.Regular
)
local iconNames: { [string]: string } = {
    Chevron = "chevron-small-right",
    Close = "x-small",
    Sparkle = "star",
    Save = "floppy-disk",
    New = "plus-small",
    Duplicate = "two-stacked-squares",
    SaveCopy = "stacked-squares-plus",
    Delete = "trash-can",
    Undo = "arrow-curl-to-left",
    Redo = "arrow-curl-to-right",
    Import = "arrow-down-to-line",
    Export = "arrow-up-from-line",
    Play = "play-small",
    Pause = "pause-small",
    Replay = "arrow-spin-clockwise",
    Clear = "stop-small",
    Options = "three-sliders-horizontal",
    Fit = "frame-expanded",
    Emit = "star",
    Visible = "eye",
    Hidden = "eye-slash",
    Solo = "headphones",
    Lock = "lock-closed",
    Rename = "pencil",
    Zoom = "magnifying-glass-plus",
    Search = "magnifying-glass",
    Loop = "two-arrows-loop-clockwise"
}
local function iconText(kind: string, filled: boolean?): string
    local name = assert(iconNames[kind], "Unknown Builder icon")
    return if filled then "<b>" .. name .. "</b>" else name
end
function W.SetIcon(icon: TextLabel, kind: string, filled: boolean?): ()
    -- Preserve the current variant when only changing the icon (Play / Pause).
    local useFilled = if filled == nil then icon.Text:sub(1, 3) == "<b>" else filled
    local text = iconText(kind, useFilled)
    if not icon.RichText then
        icon.RichText = true
    end
    if icon.Text ~= text then
        icon.Text = text
    end
end
function W.Icon(scope: Scope, parent: GuiObject, kind: string, color: (Color3 | Token)?, props: Props?): TextLabel
    local filled = props and props.Filled == true
    local p: Props = {
        Parent = parent,
        Name = kind .. "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(16, 16),
        Active = false,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        FontFace = iconFont,
        Text = iconText(kind, filled),
        TextColor3 = color or C.Text,
        TextScaled = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        RichText = true,
        ZIndex = parent.ZIndex + 1
    }
    for k, v in props or {} do
        if k ~= "Filled" then
            p[k] = v
        end
    end
    return styled(scope, parent, "TextLabel", p) :: TextLabel
end
function W.IconButton(
    scope: Scope,
    parent: GuiObject,
    text: string,
    kind: string,
    action: () -> (),
    props: Props?
): (TextButton, TextLabel)
    local p: Props = { TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left }
    for k, v in props or {} do
        p[k] = v
    end
    local button: TextButton = W.Button(scope, parent, text, action, p)
    scope:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 5) }
    -- Child coordinates include UIPadding; compensate to put the icon at x=12.
    local icon = W.Icon(scope, button, kind, button.TextColor3, {
        Name = "ButtonIcon",
        Filled = true,
        Position = UDim2.new(0, -12, 0.5, 0),
        Size = UDim2.fromOffset(14, 14)
    })
    table.insert(
        scope,
        button:GetPropertyChangedSignal("TextColor3"):Connect(function()
            icon.TextColor3 = button.TextColor3
        end)
    )
    return button, icon
end
function W.Contains(gui: GuiObject, point: Vector2): boolean
    local at, size = gui.AbsolutePosition, gui.AbsoluteSize
    if point.X < at.X or point.Y < at.Y or point.X > at.X + size.X or point.Y > at.Y + size.Y then
        return false
    end
    local ancestor = gui
    while ancestor do
        if ancestor:IsA("GuiObject") then
            if not ancestor.Visible then
                return false
            end
            if ancestor.ClipsDescendants then
                local a, s = ancestor.AbsolutePosition, ancestor.AbsoluteSize
                if point.X < a.X or point.Y < a.Y or point.X > a.X + s.X or point.Y > a.Y + s.Y then
                    return false
                end
            end
        end
        ancestor = ancestor.Parent
    end
    return gui.Parent ~= nil
end
function W.InstallTooltips(scope: Scope, desktop: GuiObject, app: App): ()
    local textService = game:GetService("TextService")
    local tip = W.Frame(scope, desktop, {
        Name = "ParameterTooltip",
        Visible = false,
        Active = false,
        ZIndex = 40000,
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Raised,
        Size = UDim2.fromOffset(340, 70)
    })
    W.Corner(scope, tip, 6)
    W.Stroke(scope, tip, { Color = C.Border, Thickness = 1 })
    local title = W.Text(scope, tip, "", {
        Name = "TooltipTitle",
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 20),
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        TextColor3 = C.Accent
    })
    local body = W.Text(scope, tip, "", {
        Name = "TooltipBody",
        Position = UDim2.fromOffset(12, 32),
        Size = UDim2.new(1, -24, 1, -42),
        TextSize = 12,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    local candidate: { Gui: GuiObject, Name: string, Help: string | (() -> string) }? = nil
    local elapsed = 0
    local width, height = 340, 70
    function app:HideTooltip()
        candidate = nil
        elapsed = 0
        tip.Visible = false
    end
    function app:BindTooltip(ownerScope, gui, name, help)
        table.insert(
            ownerScope,
            gui.MouseEnter:Connect(function(x, y)
                if self.Hub.Drag or self.DropdownScope or (self.ModalScope and gui.ZIndex < 30000) then
                    return
                end
                self:HideTooltip()
                candidate = { Gui = gui, Name = name, Help = help }
                if type(x) == "number" and type(y) == "number" then
                    self.Hub.Position = Vector2.new(x, y)
                end
            end)
        )
        table.insert(
            ownerScope,
            gui.MouseLeave:Connect(function()
                if candidate and candidate.Gui == gui then
                    self:HideTooltip()
                end
            end)
        )
        table.insert(ownerScope, function()
            if candidate and candidate.Gui == gui then
                self:HideTooltip()
            end
        end)
    end
    function app:TickTooltip(dt: number)
        if not candidate then
            return
        end
        local point = self.Hub.Position
        if
            self.Hub.Drag
            or not W.Contains(candidate.Gui, point)
            or (self.ModalScope and candidate.Gui.ZIndex < 30000)
        then
            self:HideTooltip()
            return
        end
        elapsed += dt
        if elapsed < 0.3 then
            return
        end
        if not tip.Visible then
            width = math.min(340, desktop.Size.X.Offset - 16)
            local help = if type(candidate.Help) == "function" then candidate.Help() else candidate.Help
            local bounds = textService:GetTextSize(help, body.TextSize, body.Font, Vector2.new(width - 24, 10000))
            local titleHeight = math.max(22, math.ceil(title.TextSize * 1.3))
            title.Size = UDim2.new(1, -24, 0, titleHeight)
            title.TextTruncate = Enum.TextTruncate.AtEnd
            body.Position = UDim2.fromOffset(12, 12 + titleHeight)
            body.Size = UDim2.new(1, -24, 0, bounds.Y + 2)
            height = bounds.Y + titleHeight + 24
            title.Text = candidate.Name
            body.Text = help
            tip.Size = UDim2.fromOffset(width, height)
            tip.Visible = true
        end
        local p = (point - desktop.AbsolutePosition) / math.max(self:Scale(), 0.001)
        local x, y = p.X + 16, p.Y + 20
        if x + width > desktop.Size.X.Offset - 8 then
            x = p.X - width - 16
        end
        if y + height > desktop.Size.Y.Offset - 8 then
            y = p.Y - height - 12
        end
        tip.Position = UDim2.fromOffset(
            math.clamp(x, 8, math.max(8, desktop.Size.X.Offset - width - 8)),
            math.clamp(y, 8, math.max(8, desktop.Size.Y.Offset - height - 8))
        )
    end
    table.insert(
        scope,
        app.Hub.Input.InputBegan:Connect(function()
            app:HideTooltip()
        end)
    )
    if app.Hub.FocusLost then
        table.insert(
            scope,
            app.Hub.FocusLost:Connect(function()
                app:HideTooltip()
            end)
        )
    end
    table.insert(scope, function()
        candidate = nil
    end)
    W.InstallDragReadout(scope, desktop, app)
    W.InstallDropdowns(scope, desktop, app)
end
function W.StepPlaces(step: number): number
    for places = 0, 9 do
        local scaled = step * 10 ^ places
        if math.abs(scaled - math.round(scaled)) < 0.000000001 then
            return places
        end
    end
    return 9
end
function W.SnapNumber(value: number, step: number, minimum: number?, maximum: number?): number
    if step > 0 then
        -- Use integer decimal ticks, not repeated floating-point additions.
        local factor = 10 ^ W.StepPlaces(step)
        local increment = math.round(step * factor)
        if increment > 0 then
            value = math.round(value * factor / increment) * increment / factor
        end
    end
    if minimum ~= nil then
        value = math.max(minimum, value)
    end
    if maximum ~= nil then
        value = math.min(maximum, value)
    end
    return if value == 0 then 0 else value
end
local snapDefaults: { [string]: number } =
    { ScaleSnap = 0.01, OffsetSnap = 1, RotationSnap = 1, TimelineSnap = 1, ZoomSnap = 0.01, PixelSnap = 1 }
function W.DragStep(app: App, key: SnapKey, base: number?): number
    local settings: SnapSettings = if app.Preview then app.Preview.Settings else {}
    local step = base or (settings :: { [SnapKey]: number? })[key] or snapDefaults[key] or 1
    if not app.Hub.ShiftDown then
        return step
    end
    if key == "RotationSnap" then
        return math.max(step, settings.ShiftRotationSnap or 15)
    end
    return (if step > 0 then step else snapDefaults[key] or 1) * (settings.ShiftMultiplier or 10)
end
function W.PixelSnapStep(step: number): number
    -- UDim offsets are integer pixels. Choose a whole-pixel multiple that also satisfies
    -- a fractional step (e.g. a 2.5 px step permits 0, 5, 10, ...).
    if step <= 0 then
        return 1
    end
    local denominator = 10 ^ W.StepPlaces(step)
    local numerator = math.round(step * denominator)
    local a, b = numerator, denominator
    while b ~= 0 do
        a, b = b, a % b
    end
    return math.max(1, numerator / a)
end
function W.SnapKeyTime(time: number, previous: number, nextTime: number, current: number, step: number): number
    -- Leave enough space for Roblox's float32 key times to stay distinct.
    local low, high = previous + 0.00000012, nextTime - 0.00000012
    if low > high then
        return current
    end
    if step <= 0 then
        return math.clamp(time, low, high)
    end
    local factor = 10 ^ W.StepPlaces(step)
    local increment = math.round(step * factor)
    if increment <= 0 then
        return current
    end
    local first = math.ceil(low * factor / increment)
    local last = math.floor(high * factor / increment)
    if first > last then
        return current
    end
    return math.clamp(math.round(time * factor / increment), first, last) * increment / factor
end
function W.ReadoutNumber(value: number, step: number?): string
    if value == 0 then
        return "0"
    end
    if step and step > 0 then
        local snapped = W.SnapNumber(value, step)
        -- Only suppress storage noise; retain precise typed or tightly packed keys.
        if math.abs(value - snapped) <= math.max(0.000000001, math.abs(value) * 0.0000001) then
            local text = string.format("%." .. W.StepPlaces(step) .. "f", snapped)
            if text:find(".", 1, true) then
                text = text:gsub("0+$", ""):gsub("%.$", "")
            end
            return if text == "-0" then "0" else text
        end
    end
    return string.format("%.6g", value)
end
function W.ColorReadout(color: Color3): string
    return W.Hex(color)
        .. "   RGB ("
        .. math.round(color.R * 255)
        .. ", "
        .. math.round(color.G * 255)
        .. ", "
        .. math.round(color.B * 255)
        .. ")"
end
function W.InstallDragReadout(scope: Scope, desktop: GuiObject, app: App): ()
    local textService = game:GetService("TextService")
    local tip = W.Frame(scope, desktop, {
        Name = "DragReadout",
        Visible = false,
        Active = false,
        ZIndex = 41000,
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Raised,
        Size = UDim2.fromOffset(240, 60)
    })
    W.Corner(scope, tip, 6)
    W.Stroke(scope, tip, { Color = C.Border, Thickness = 1 })
    local title = W.Text(scope, tip, "", {
        Name = "DragReadoutTitle",
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 18),
        Font = Enum.Font.SourceSansBold,
        TextSize = 12,
        TextColor3 = C.Accent,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local value = W.Text(scope, tip, "", {
        Name = "DragReadoutValue",
        Position = UDim2.fromOffset(12, 30),
        Size = UDim2.new(1, -24, 1, -38),
        Font = Enum.Font.Code,
        TextSize = 12,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    local live = true
    local lastName: string?, lastValue: string?, lastLimit: number? = nil, nil, nil
    local width, height = 240, 60
    function app:HideDragReadout()
        if live then
            tip.Visible = false
        end
    end
    function app:ShowDragReadout(name, text)
        if not live or not self.Alive or not self.Hub.Drag then
            return
        end
        self:HideTooltip()
        local limit = math.max(40, math.min(460, desktop.Size.X.Offset - 16))
        if name ~= lastName or text ~= lastValue or limit ~= lastLimit then
            lastName, lastValue, lastLimit = name, text, limit
            local titleBounds =
                textService:GetTextSize(name, title.TextSize, title.Font, Vector2.new(limit - 24, 10000))
            local valueBounds =
                textService:GetTextSize(text, value.TextSize, value.Font, Vector2.new(limit - 24, 10000))
            width = math.min(limit, math.max(160, math.ceil(math.max(titleBounds.X, valueBounds.X)) + 24))
            height = math.ceil(valueBounds.Y) + 38
            title.Text = name
            value.Text = text
            tip.Size = UDim2.fromOffset(width, height)
        end
        local p = (self.Hub.Position - desktop.AbsolutePosition) / math.max(self:Scale(), 0.001)
        local x, y = p.X + 16, p.Y + 20
        if x + width > desktop.Size.X.Offset - 8 then
            x = p.X - width - 16
        end
        if y + height > desktop.Size.Y.Offset - 8 then
            y = p.Y - height - 12
        end
        tip.Position = UDim2.fromOffset(
            math.clamp(x, 8, math.max(8, desktop.Size.X.Offset - width - 8)),
            math.clamp(y, 8, math.max(8, desktop.Size.Y.Offset - height - 8))
        )
        tip.Visible = true
    end
    -- The existing input hub owns release and focus-loss handling. There is no extra
    -- heartbeat or per-drag instance/state allocation for this overlay.
    local function hide()
        app:HideDragReadout()
    end
    app.Hub.OnDragEnded = hide
    table.insert(scope, function()
        live = false
        if app.Hub.OnDragEnded == hide then
            app.Hub.OnDragEnded = nil
        end
    end)
end
function W.Watch(scope: Scope, state: unknown, callback: () -> ()): ()
    -- A list can rebuild and clean a child scope during the current Fusion update. Remove
    -- its listener immediately, including any observer already queued to run.
    local live = true
    local disconnect = scope:Observer(state):onChange(function()
        if live then
            callback()
        end
    end)
    table.insert(scope, function()
        live = false
        disconnect()
    end)
    callback()
end
function W.Number(
    scope: Scope,
    parent: GuiObject,
    app: App,
    get: () -> number,
    set: (number) -> (),
    suppliedProps: Props?,
    suppliedOptions: NumberOptions?
): (Frame, TextBox)
    local options: NumberOptions = suppliedOptions or {}
    local props: Props = suppliedProps or {}
    local wrap = W.Frame(scope, parent, props)
    local box
    local function refresh()
        local mixed = options.Mixed and options.Mixed()
        box.PlaceholderText = if mixed then "Multiple values" else ""
        if not box:IsFocused() then
            box.Text = if mixed then "" else string.format("%.6g", get())
        end
    end
    local function commit(text: string)
        if options.Mixed and options.Mixed() and text:match("^%s*$") then
            return
        end
        local n = tonumber(text)
        if not n or n ~= n or math.abs(n) == math.huge then
            app:Status("Enter a finite number", true)
            refresh()
            return
        end
        if options.Mixed and not options.Mixed() and n == get() then
            refresh()
            return
        end
        app:Try(function()
            assert(not options.Integer or n % 1 == 0, "This field requires an integer")
            assert(options.Min == nil or n >= options.Min, "Value is below the minimum")
            assert(options.Max == nil or n <= options.Max, "Value is above the maximum")
            set(n)
        end)
        refresh()
    end
    box = W.Box(scope, wrap, "", commit, { Size = UDim2.new(1, if options.NoButtons then 0 else -38, 1, 0) })
    if not options.NoButtons then
        W.Button(scope, wrap, "-", function()
            commit(tostring(get() - (options.Step or 1)))
        end, { Position = UDim2.new(1, -36, 0, 0), Size = UDim2.fromOffset(17, 28) })
        W.Button(scope, wrap, "+", function()
            commit(tostring(get() + (options.Step or 1)))
        end, { Position = UDim2.new(1, -17, 0, 0), Size = UDim2.fromOffset(17, 28) })
    end
    W.Watch(scope, app.Revision, refresh)
    return wrap, box
end
function W.Hub(scope: Scope, input: Input, mouseMoved: RBXScriptSignal?, focusLost: RBXScriptSignal?): Hub
    if not focusLost then
        pcall(function()
            focusLost = input.WindowFocusReleased
        end)
    end
    local hub = { Drag = nil, Position = Vector2.zero, Input = input, FocusLost = focusLost, ShiftDown = false } :: Hub
    local keys: { [Enum.KeyCode]: boolean } = {}
    function hub:IsKeyDown(key: Enum.KeyCode): boolean
        -- UI Labs forwards widget events, but missing methods fall back to native
        -- UserInputService. Its key polling can disagree with the widget. Honor observed
        -- presses AND releases; only poll keys we have not observed yet.
        local observed = keys[key]
        if observed ~= nil then
            return observed
        end
        local ok, down = pcall(function()
            return input:IsKeyDown(key)
        end)
        return ok and down == true
    end
    local function syncShift()
        hub.ShiftDown = hub:IsKeyDown(Enum.KeyCode.LeftShift) or hub:IsKeyDown(Enum.KeyCode.RightShift)
    end
    local function keyChanged(event: InputObject, down: boolean): ()
        if event.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        local key = event.KeyCode
        keys[key] = down
        if key ~= Enum.KeyCode.LeftShift and key ~= Enum.KeyCode.RightShift then
            return
        end
        local previous = hub.ShiftDown
        syncShift()
        if hub.ShiftDown == previous then
            return
        end
        -- Re-evaluate the same raw pointer position when a modifier changes. This keeps
        -- snapping reversible during one drag and one undo gesture.
        if hub.Drag then
            hub.Drag.Move(hub.Position)
        end
    end
    function hub:End(deferFinish: boolean?, cancelled: boolean?): ()
        local drag = self.Drag
        self.Drag = nil
        if self.OnDragEnded then
            self.OnDragEnded()
        end
        if drag and drag.Finish then
            if deferFinish then
                task.defer(function()
                    drag.Finish(cancelled == true)
                end)
            else
                drag.Finish(cancelled == true)
            end
        end
    end
    function hub:Start(event: InputObject, move: (Vector2) -> (), finish: ((boolean) -> ())?, owner: GuiObject): ()
        self:End(false, true)
        syncShift()
        self.Drag = { Move = move, Finish = finish, Input = event, Type = event.UserInputType, Owner = owner }
        local p = event.Position
        self.Position = Vector2.new(p.X, p.Y)
        move(self.Position)
    end
    local function move(pos: Vector2): ()
        hub.Position = Vector2.new(pos.X, pos.Y)
        if hub.Drag then
            hub.Drag.Move(hub.Position)
        end
    end
    table.insert(
        scope,
        input.InputBegan:Connect(function(event)
            keyChanged(event, true)
        end)
    )
    table.insert(
        scope,
        input.InputChanged:Connect(function(event)
            if event.UserInputType == Enum.UserInputType.MouseMovement then
                if not hub.Drag or hub.Drag.Type ~= Enum.UserInputType.Touch then
                    move(event.Position)
                end
            elseif event.UserInputType == Enum.UserInputType.Touch and (not hub.Drag or hub.Drag.Input == event) then
                move(event.Position)
            end
        end)
    )
    table.insert(
        scope,
        input.InputEnded:Connect(function(event)
            keyChanged(event, false)
            local drag = hub.Drag
            if
                drag
                and event.UserInputType == drag.Type
                and (drag.Type ~= Enum.UserInputType.Touch or event == drag.Input)
            then
                hub:End()
            end
        end)
    )
    if mouseMoved then
        table.insert(scope, mouseMoved:Connect(move))
    end
    if focusLost then
        table.insert(
            scope,
            focusLost:Connect(function()
                hub:End(false, true)
                table.clear(keys)
                hub.ShiftDown = false
            end)
        )
    end
    table.insert(scope, function()
        hub.Drag = nil
        hub.ShiftDown = false
        table.clear(keys)
    end)
    return hub
end
function W.Drag(
    scope: Scope,
    gui: GuiObject,
    app: App,
    onMove: (Vector2) -> (),
    onStart: ((Vector2) -> ())?,
    readout: (() -> (string, string))?,
    options: DragOptions?
): ()
    local editorOnly = options and options.EditorOnly == true
    table.insert(
        scope,
        gui.InputBegan:Connect(function(input)
            if not app.Alive then
                return
            end
            if
                input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch
            then
                return
            end
            app.Hub:End()
            local origin = Vector2.new(input.Position.X, input.Position.Y)
            local threshold = (if options then options.Threshold or 0 else 0) * math.max(app:Scale(), 0.001)
            local started, transaction = false, nil
            local function begin()
                started = true
                if not editorOnly then
                    app.Model:Finish()
                    app.Model:Begin()
                    transaction = app.Model.Transaction
                end
            end
            if threshold == 0 then
                begin()
            end
            if app.HideTooltip then
                app:HideTooltip()
            end
            if onStart then
                local p = input.Position
                if
                    not app:Try(function()
                        (onStart :: (Vector2) -> ())(Vector2.new(p.X, p.Y))
                    end)
                then
                    if started and not editorOnly then
                        app.Model:Finish()
                    end
                    return
                end
            end
            app.Hub:Start(input, function(p)
                if not started then
                    if (p - origin).Magnitude < threshold then
                        return
                    end
                    begin()
                end
                local ok = app:Try(function()
                    onMove(p)
                    if readout and app.ShowDragReadout then
                        app:ShowDragReadout(readout())
                    end
                end)
                if not ok and app.HideDragReadout then
                    app:HideDragReadout()
                end
            end, function(cancelled)
                -- A deferred finish from a removed handle must not close a later drag.
                if app.Alive and started and not editorOnly and app.Model.Transaction == transaction then
                    app:Try(function()
                        app.Model:Finish()
                    end)
                end
                if app.Alive and options and options.Finish then
                    app:Try(function()
                        ((options :: DragOptions).Finish :: (boolean) -> ())(cancelled)
                    end)
                end
            end, gui)
        end)
    )
    local function stop()
        if app.Hub.Drag and app.Hub.Drag.Owner == gui then
            -- Finish notifies Fusion observers. Wait until the current child-scope
            -- cleanup has returned, while ending input and hiding the readout now.
            if app.Alive then
                app.Hub:End(true)
            else
                app.Hub.Drag = nil
            end
        end
    end
    table.insert(scope, gui.Destroying:Connect(stop))
    table.insert(scope, stop)
end
function W.Hex(color: Color3): string
    return string.format(
        "#%02X%02X%02X",
        math.clamp(math.round(color.R * 255), 0, 255),
        math.clamp(math.round(color.G * 255), 0, 255),
        math.clamp(math.round(color.B * 255), 0, 255)
    )
end
function W.ParseHex(text: string): Color3
    local h = text:gsub("#", ""):gsub("%s", "")
    assert(h:match("^%x%x%x%x%x%x$"), "Enter a six-digit hex color")
    return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
end
-- A scoped popup is parented above scrollers, so property menus never clip.
function W.InstallDropdowns(scope: Scope, desktop: GuiObject, app: App): ()
    function app:CloseDropdown()
        local popup = self.DropdownScope
        self.DropdownScope = nil
        self.DropdownAnchor = nil
        if popup then
            Fusion.doCleanup(popup)
        end
    end
    function app:ShowDropdown(
        anchor: GuiObject,
        options: { string },
        current: string,
        choose: (string) -> (),
        requestedWidth: number?
    )
        if self.DropdownAnchor == anchor then
            self:CloseDropdown()
            return
        end
        self:CloseDropdown()
        self:HideTooltip()
        self.Hub:End(false, true)
        local popup: Scope = Fusion.innerScope(scope)
        self.DropdownScope = popup
        self.DropdownAnchor = anchor
        -- Parent cleanup can destroy a still-open popup before its anchor. Clear these
        -- references before the anchor's cleanup tries to close it again.
        table.insert(popup, function()
            if self.DropdownScope == popup then
                self.DropdownScope = nil
                self.DropdownAnchor = nil
            end
        end)
        local scale = math.max(self:Scale(), 0.001)
        local at = (anchor.AbsolutePosition - desktop.AbsolutePosition) / scale
        local available = desktop.Size
        local width = math.min(available.X.Offset - 16, math.max(requestedWidth or 150, anchor.AbsoluteSize.X / scale))
        local rowHeight = math.max(28, W.RowHeight(self))
        local totalHeight = #options * rowHeight + 8
        local height = math.min(totalHeight, available.Y.Offset - 16, 480)
        local x = math.clamp(at.X, 4, math.max(4, available.X.Offset - width - 4))
        local y = at.Y + anchor.AbsoluteSize.Y / scale + 3
        if y + height > available.Y.Offset - 4 then
            y = math.max(4, at.Y - height - 3)
        end
        local blocker = W.Button(popup, desktop, "", function()
            self:CloseDropdown()
        end, {
            Name = "DropdownDismiss",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            ZIndex = 35000
        })
        local menu = W.Frame(popup, blocker, {
            Name = "DropdownMenu",
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(width, height),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Panel,
            ZIndex = 35002,
            Active = true
        })
        W.Stroke(popup, menu, { Color = C.Border, Thickness = 1 })
        local list = if totalHeight > height
            then W.Scroll(popup, menu, {
                Name = "DropdownScroll",
                Size = UDim2.fromScale(1, 1),
                AutomaticCanvasSize = Enum.AutomaticSize.None,
                CanvasSize = UDim2.fromOffset(0, totalHeight + W.Metrics.ScrollTop + W.Metrics.ScrollBottom)
            })
            else nil
        local selected = table.find(options, current) or 1
        local buttons: { TextButton } = {}
        local function highlight()
            for i, button in buttons do
                W.SetColor(button, "BackgroundColor3", if i == selected then C.Raised else C.Panel)
                W.SetColor(button, "TextColor3", if options[i] == current then C.Accent else C.Text)
            end
        end
        local function reveal()
            if not list then
                return
            end
            local top = 4 + (selected - 1) * rowHeight + W.Metrics.ScrollTop
            local bottom = top + rowHeight + W.Metrics.ScrollBottom
            local y = list.CanvasPosition.Y
            if top < y then
                y = top
            elseif bottom > y + height then
                y = bottom - height
            end
            list.CanvasPosition = Vector2.new(0, math.max(0, y))
        end
        local function accept(index: number)
            local value = options[index]
            self:CloseDropdown()
            self:Try(function()
                choose(value)
            end)
        end
        for i, value in options do
            local button: TextButton = W.Button(popup, list or menu, tostring(value), function()
                accept(i)
            end, {
                Name = "DropdownOption_" .. tostring(value),
                Position = UDim2.fromOffset(4, 4 + (i - 1) * rowHeight),
                Size = UDim2.new(1, -8, 0, rowHeight),
                TextXAlignment = Enum.TextXAlignment.Left
            })
            popup:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }
            buttons[i] = button
            table.insert(
                popup,
                button.MouseEnter:Connect(function()
                    selected = i
                    highlight()
                end)
            )
        end
        highlight()
        reveal()
        table.insert(
            popup,
            self.Hub.Input.InputBegan:Connect(function(event)
                if event.UserInputType ~= Enum.UserInputType.Keyboard then
                    return
                end
                if event.KeyCode == Enum.KeyCode.Escape then
                    self:CloseDropdown()
                elseif event.KeyCode == Enum.KeyCode.Up then
                    selected = math.max(1, selected - 1)
                    highlight()
                    reveal()
                elseif event.KeyCode == Enum.KeyCode.Down then
                    selected = math.min(#options, selected + 1)
                    highlight()
                    reveal()
                elseif event.KeyCode == Enum.KeyCode.Return or event.KeyCode == Enum.KeyCode.KeypadEnter then
                    accept(selected)
                end
            end)
        )
        for _, property in { "AbsolutePosition", "AbsoluteSize", "Visible" } do
            table.insert(
                popup,
                anchor:GetPropertyChangedSignal(property):Connect(function()
                    self:CloseDropdown()
                end)
            )
        end
        table.insert(
            popup,
            anchor.Destroying:Connect(function()
                self:CloseDropdown()
            end)
        )
    end
    if app.Hub.FocusLost then
        table.insert(
            scope,
            app.Hub.FocusLost:Connect(function()
                app:CloseDropdown()
            end)
        )
    end
    table.insert(scope, function()
        app.DropdownScope = nil
        app.DropdownAnchor = nil
    end)
end
function W.Dropdown(
    scope: Scope,
    parent: GuiObject,
    app: App,
    get: () -> string,
    set: (string) -> (),
    options: { string },
    props: Props?,
    canOpen: (() -> boolean)?
): TextButton
    local button
    local p: Props = { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Left }
    for key, value in props or {} do
        p[key] = value
    end
    button = W.Button(scope, parent, "", function()
        if canOpen and not canOpen() then
            app:Status("Unlock this layer to edit its properties", true)
            return
        end
        app:ShowDropdown(button, options, get(), set)
    end, p)
    scope:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 18) }
    W.Icon(scope, button, "Chevron", C.Muted, {
        Rotation = 90,
        Position = UDim2.new(1, 9, 0.5, 0),
        Size = UDim2.fromOffset(12, 12)
    })
    W.Watch(scope, app.Revision, function()
        button.Text = tostring(get())
    end)
    table.insert(scope, function()
        if app.DropdownAnchor == button then
            app:CloseDropdown()
        end
    end)
    return button
end
function W.Slider(
    scope: Scope,
    parent: GuiObject,
    app: App,
    get: () -> number,
    set: (number) -> (),
    props: Props?,
    options: SliderOptions
): (Frame, () -> ())
    local wrap = W.Frame(scope, parent, props)
    W.Icon(scope, wrap, "Zoom", C.Muted, {
        Name = "ZoomIcon",
        Position = UDim2.new(0, 8, 0.5, 0),
        Size = UDim2.fromOffset(15, 15)
    })
    local caption = W.Text(scope, wrap, options.Label or "", {
        Position = UDim2.fromOffset(22, 0),
        Size = UDim2.new(0, 44, 1, 0),
        TextColor3 = C.Text,
        TextSize = 11
    })
    local refresh: () -> ()
    local value: TextBox = W.Box(scope, wrap, "", function(text: string)
        app:Try(function()
            text = text:match("^%s*(.-)%s*$") :: string
            if options.Unit and text:sub(-#options.Unit) == options.Unit then
                text = text:sub(1, -#options.Unit - 1)
            end
            local n = tonumber(text)
            assert(n and n == n and math.abs(n) < math.huge, "Enter a finite number")
            n /= (options.ValueScale or 1)
            assert(n >= options.Min and n <= options.Max, "Value is outside the allowed range")
            set(n)
            app:Touch()
        end)
        refresh()
    end, {
        Name = options.InputName or "SliderValue",
        Position = UDim2.new(1, -72, 0, 0),
        Size = UDim2.new(0, 72, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        Unit = options.Unit
    })
    local input: TextButton = W.Button(scope, wrap, "", function() end, {
        Name = "SliderTrack",
        Position = UDim2.fromOffset(72, 0),
        Size = UDim2.new(1, -154, 1, 0),
        BackgroundTransparency = 1,
        AutoButtonColor = false
    })
    local track = W.Frame(scope, input, {
        Position = UDim2.new(0, 0, 0.5, -2),
        Size = UDim2.new(1, 0, 0, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Border
    })
    local fill =
        W.Frame(scope, track, { Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0, BackgroundColor3 = C.Accent })
    local thumb = W.Frame(scope, input, {
        Name = "SliderThumb",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(12, 16),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Text
    })
    W.Corner(scope, thumb, 3)
    local function layoutInput()
        local padding = value:FindFirstChildOfClass("UIPadding") :: UIPadding
        local sample = string.format("%.2f", options.Max * (options.ValueScale or 1))
        local measured =
            game:GetService("TextService"):GetTextSize(sample, value.TextSize, value.Font, Vector2.new(1000, 1000)).X
        local width = math.max(72, math.ceil(measured) + padding.PaddingLeft.Offset + padding.PaddingRight.Offset + 2)
        value.Position = UDim2.new(1, -width, 0, 0)
        value.Size = UDim2.new(0, width, 1, 0)
        input.Size = UDim2.new(1, -82 - width, 1, 0)
    end
    table.insert(scope, value:GetPropertyChangedSignal("TextSize"):Connect(layoutInput))
    table.insert(
        scope,
        (value:FindFirstChildOfClass("UIPadding") :: UIPadding):GetPropertyChangedSignal("PaddingRight"):Connect(
            layoutInput
        )
    )
    layoutInput()
    refresh = function()
        local n = math.clamp(get(), options.Min, options.Max)
        local fraction = (n - options.Min) / (options.Max - options.Min)
        thumb.Position = UDim2.fromScale(fraction, 0.5)
        fill.Size = UDim2.fromScale(fraction, 1)
        if not value:IsFocused() then
            value.Text = if options.Format
                then options.Format(n)
                else W.ReadoutNumber(n * (options.ValueScale or 1), options.Step)
        end
    end
    table.insert(
        scope,
        input.InputBegan:Connect(function(event)
            if
                event.UserInputType ~= Enum.UserInputType.MouseButton1
                and event.UserInputType ~= Enum.UserInputType.Touch
            then
                return
            end
            if not app.Alive or app.DropdownScope or (app.ModalScope and input.ZIndex < 30000) then
                return
            end
            app:HideTooltip()
            app.Hub:Start(event, function(point)
                local fraction =
                    math.clamp((point.X - input.AbsolutePosition.X) / math.max(input.AbsoluteSize.X, 1), 0, 1)
                local n = W.SnapNumber(
                    options.Min + fraction * (options.Max - options.Min),
                    W.DragStep(app, "ZoomSnap", options.Step or 0),
                    options.Min,
                    options.Max
                )
                app:Try(function()
                    set(n)
                end)
                refresh()
                app:ShowDragReadout(
                    options.Label or "Slider",
                    (if options.Format then options.Format(n) else W.ReadoutNumber(n)) .. (options.Unit or "")
                )
            end, function()
                app:MarkSessionDirty()
            end, input)
        end)
    )
    table.insert(scope, function()
        if app.Hub.Drag and app.Hub.Drag.Owner == input then
            app.Hub:End(false, true)
        end
    end)
    app:BindTooltip(scope, caption, options.Label or "Slider", options.Help or "Drag the slider to change this value.")
    app:BindTooltip(scope, value, options.Label or "Slider", options.Help or "Type to set this value.")
    W.Watch(scope, app.Revision, refresh)
    return wrap, refresh
end

return W
