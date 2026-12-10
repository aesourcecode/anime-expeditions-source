local Fusion = require(script.Parent.Dependencies).Fusion
local W = require(script.Parent.Widgets)
local Sources = require(script.Parent.AssetSources)
local C = W.Colors
type Scope = W.Scope
export type Record = {
    Entry: ObjectValue,
    Error: string?,
    Gradients: number,
    Images: number,
    Kind: string,
    Module: Instance?,
    Name: string
}
type AssetSources<Self, Image, Gradient> = {
    read Busy: boolean,
    read Gradients: { Gradient },
    read Images: { Image },
    read Records: { Record },
    read Refresh: (Self, boolean?) -> (),
    read Register: (Self, { Instance }, string) -> (),
    read Remove: (Self, ObjectValue) -> (),
    read Watch: (Self, Scope, () -> ()) -> ()
}
type App<Self, Sources, Image, Gradient> = {
    read AssetSources: Sources & AssetSources<Sources, Image, Gradient>,
    read BindTooltip: (Self, Scope, Instance, string, string | (() -> string)) -> (),
    read SetModalPage: (Self, Scope, () -> (), string) -> (),
    read Try: (Self, () -> ()) -> boolean
}
type Row = { Detail: TextLabel, Name: TextLabel, Record: Record, Root: Frame }
return function<Self, Sources, Image, Gradient>(
    outerScope: Scope,
    parent: Instance,
    app: Self & App<Self, Sources, Image, Gradient>,
    initialKind: string?,
    onClose: (() -> ())?
)
    local scope = Fusion.innerScope(outerScope)
    local visible: { [GuiObject]: boolean } = {}
    for _, child in parent:GetChildren() do
        if child:IsA("GuiObject") then
            visible[child] = child.Visible
            child.Visible = false
        end
    end
    local alive = true
    table.insert(scope, function()
        alive = false
        for child, value in visible do
            if child.Parent == parent then
                child.Visible = value
            end
        end
    end)
    local root = W.Frame(scope, parent, {
        Name = "ModuleSourcesPanel",
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Panel,
        Active = true
    })
    local function close()
        Fusion.doCleanup(scope)
        if onClose then
            onClose()
        end
    end
    app:SetModalPage(scope, close, "Module Sources")
    local kind = initialKind or "Both"
    W.Text(scope, root, "Select ModuleScripts in Explorer, then mark them as image or gradient sources.", {
        Size = UDim2.new(1, 0, 0, 30),
        Font = Enum.Font.SourceSansSemibold,
        TextSize = 14,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    W.Text(
        scope,
        root,
        "Reads returned dictionaries and nested tables. Simple return tables are parsed; other marked modules are run to obtain their data. Refresh reloads changes. Configs store copied values.",
        {
            Position = UDim2.fromOffset(0, 34),
            Size = UDim2.new(1, 0, 0, 50),
            TextColor3 = C.Muted,
            TextSize = 11,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top
        }
    )
    local kindButton
    kindButton = W.Dropdown(
        scope,
        root,
        app,
        function()
            return kind
        end,
        function(value)
            kind = value
            kindButton.Text = value
        end,
        Sources.Kinds,
        { Name = "ModuleSourceKind", Position = UDim2.fromOffset(0, 90), Size = UDim2.fromOffset(148, 30) }
    )
    local mark = W.IconButton(scope, root, "Mark Selected", "New", function()
        app:Try(function()
            app.AssetSources:Register(game:GetService("Selection"):Get(), kind)
        end)
    end, { Name = "MarkModuleSources", Position = UDim2.fromOffset(156, 90), Size = UDim2.fromOffset(164, 30) })
    local refresh = W.IconButton(scope, root, "Refresh", "Replay", function()
        app:Try(function()
            app.AssetSources:Refresh(true)
        end)
    end, { Name = "RefreshModuleSources", Position = UDim2.fromOffset(328, 90), Size = UDim2.fromOffset(112, 30) })
    local selection = W.Text(scope, root, "", {
        Name = "ModuleSourceSelection",
        Position = UDim2.fromOffset(0, 128),
        Size = UDim2.new(1, 0, 0, 24),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local function selectionChanged()
        local chosen = game:GetService("Selection"):Get()
        local count = 0
        for _, node in chosen do
            if node:IsA("ModuleScript") then
                count += 1
            end
        end
        selection.Text = if count == 0
            then "Select a ModuleScript in Explorer"
            else tostring(count) .. " ModuleScript" .. (if count == 1 then " selected" else "s selected")
        mark.Interactable = count > 0 and count == #chosen and not app.AssetSources.Busy
    end
    local signal = game:GetService("Selection").SelectionChanged
    if signal then
        table.insert(scope, signal:Connect(selectionChanged))
    end
    local scroll = W.Scroll(scope, root, {
        Name = "ModuleSourceList",
        Position = UDim2.fromOffset(0, 160),
        Size = UDim2.new(1, 0, 1, -202)
    })
    W.List(scope, scroll, 6)
    local footer = W.Text(scope, root, "", {
        Name = "ModuleSourceSummary",
        Position = UDim2.new(0, 0, 1, -32),
        Size = UDim2.new(1, 0, 0, 32),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local rows: { Row } = {}
    local function render()
        if not alive then
            return
        end
        selectionChanged()
        refresh.Interactable = not app.AssetSources.Busy
        local records = app.AssetSources.Records
        for i, record in records do
            local row = rows[i]
            if not row then
                const root: Frame = W.Frame(scope, scroll, {
                    Name = "ModuleSourceRow" .. i,
                    Size = UDim2.new(1, 0, 0, 70),
                    LayoutOrder = i,
                    BackgroundTransparency = 0,
                    BackgroundColor3 = C.Raised
                })
                W.Corner(scope, root, W.Metrics.ControlRadius)
                const created: Row = {
                    Root = root,
                    Record = record,
                    Name = W.Text(scope, root, "", {
                        Position = UDim2.fromOffset(10, 6),
                        Size = UDim2.new(1, -154, 0, 26),
                        Font = Enum.Font.SourceSansSemibold,
                        TextTruncate = Enum.TextTruncate.AtEnd
                    }),
                    Detail = W.Text(scope, root, "", {
                        Position = UDim2.fromOffset(10, 34),
                        Size = UDim2.new(1, -24, 0, 26),
                        TextSize = 11,
                        TextColor3 = C.Muted,
                        TextTruncate = Enum.TextTruncate.AtEnd
                    })
                }
                row = created
                rows[i] = created
                W.IconButton(scope, row.Root, "Locate", "Search", function()
                    if created.Record.Module then
                        game:GetService("Selection"):Set({ created.Record.Module })
                    end
                end, {
                    Name = "LocateModuleSource" .. i,
                    Position = UDim2.new(1, -142, 0, 7),
                    Size = UDim2.fromOffset(94, 26)
                })
                local remove = W.Button(scope, row.Root, "", function()
                    app:Try(function()
                        app.AssetSources:Remove(created.Record.Entry)
                    end)
                end, {
                    Name = "RemoveModuleSource" .. i,
                    Position = UDim2.new(1, -40, 0, 7),
                    Size = UDim2.fromOffset(30, 26)
                })
                W.Icon(scope, remove, "Close", C.Muted)
                app:BindTooltip(
                    scope,
                    remove,
                    "Unmark Source",
                    "Remove this reference from the pickers. The ModuleScript and existing particle configs are kept. Supports Studio undo."
                )
                app:BindTooltip(scope, row.Name, "Module Source", function()
                    local current = created.Record
                    return (if current.Module then current.Module:GetFullName() else current.Name)
                        .. (if current.Error then "\n" .. current.Error:sub(1, 350) else "\n" .. current.Kind)
                end)
            end
            row.Record = record
            row.Root.Visible = true
            row.Name.Text = record.Name
            row.Detail.Text = if record.Error
                then "Could not refresh / " .. record.Error:gsub("[\r\n]", " "):sub(1, 150) .. (if record.Images
                            + record.Gradients
                        > 0
                    then " / keeping last values"
                    else "")
                else record.Kind .. " / " .. record.Images .. " images / " .. record.Gradients .. " gradients"
            W.SetColor(row.Detail, "TextColor3", if record.Error then C.Error else C.Muted)
        end
        for i = #records + 1, #rows do
            rows[i].Root.Visible = false
        end
        footer.Text = if app.AssetSources.Busy
            then "Reading sources..."
            else #records
                .. " sources / "
                .. #app.AssetSources.Images
                .. " unique images / "
                .. #app.AssetSources.Gradients
                .. " unique gradients / Save the place to keep source references"
    end
    app.AssetSources:Watch(scope, render)
    render()
    task.defer(function()
        if alive then
            app.AssetSources:Refresh(false)
        end
    end)
end
