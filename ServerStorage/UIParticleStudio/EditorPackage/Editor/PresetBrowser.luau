local Fusion = require(script.Parent.Dependencies).Fusion
local W = require(script.Parent.Widgets)
local S = require(script.Parent.Schema)
local Presets = require(script.Parent.Parent.UIParticlePresets)
const PresetStore = require("./PresetStore")
type Selection = {
    read Config: unknown,
    read Description: string?,
    read Name: string,
    read Record: PresetStore.Record?
}
local C = W.Colors
local blank = { Texture = "rbxasset://textures/sparkle.png", Rate = 6, Lifetime = 1.2 }
return function(app, mode)
    mode = mode or "Manage"
    local scope, body = app:Modal(
        if mode == "New" then "New project" else if mode == "Add" then "Add layers" else "Reusable presets",
        920,
        660
    )
    const function status(message: unknown, isError: boolean?)
        app:Status(message, isError)
    end
    W.Text(scope, body, "Templates are copied into projects. Saving a project never replaces a template.", {
        TextColor3 = C.Muted,
        Size = UDim2.new(1, 0, 0, 48),
        TextWrapped = true
    })
    local search = W.SearchBox(scope, body, app.PresetSearch or "", {
        Name = "PresetSearch",
        PlaceholderText = "Find a template...",
        Position = UDim2.fromOffset(0, 60),
        Size = UDim2.fromOffset(300, 32)
    })
    local list = W.Scroll(scope, body, { Position = UDim2.fromOffset(0, 100), Size = UDim2.new(0, 300, 1, -146) })
    local right = W.Frame(scope, body, { Position = UDim2.fromOffset(320, 60), Size = UDim2.new(1, -320, 1, -60) })
    local title =
        W.Text(scope, right, "Blank", { Font = Enum.Font.SourceSansBold, TextSize = 16, Size = UDim2.new(1, 0, 0, 28) })
    local description = W.Text(scope, right, "", {
        Position = UDim2.fromOffset(0, 38),
        Size = UDim2.new(1, 0, 0, 60),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = C.Muted
    })
    local name = W.Box(scope, right, app.Name, nil, {
        Name = "PresetName",
        Position = UDim2.fromOffset(0, 174),
        Size = UDim2.new(1, 0, 0, 32),
        PlaceholderText = "Preset name"
    })
    W.Text(scope, right, "Save a new reusable preset", {
        Position = UDim2.fromOffset(0, 142),
        Size = UDim2.new(1, 0, 0, 24),
        Font = Enum.Font.SourceSansBold
    })
    local selected: Selection =
        { Name = "Blank", Config = blank, Description = "One particle layer with the default settings." }
    local records: { [unknown]: PresetStore.Record } = {}
    local listScope: W.Scope? = nil
    local render: () -> ()
    local function chosen()
        return if selected.Record then app.Store:Load(selected.Record) else S.Clone(selected.Config)
    end
    local function refreshRecords()
        local ok, result = pcall(function(): { [unknown]: PresetStore.Record }
            return app.Store:List()
        end)
        if ok then
            records = result
            app.SavedRecords = result
        else
            status(result, true)
        end
    end
    local function select(item: Selection)
        selected = item
        title.Text = item.Name
        local config = chosen()
        local layers = S.AsProject(config).Layers
        description.Text = (item.Description or "Saved on this Studio installation.")
            .. "\n"
            .. #layers
            .. (if #layers == 1 then " layer" else " layers")
            .. (if item.Record then " / Personal template" else " / Built-in template")
        name.Text = item.Name
    end
    local function save(layerOnly: boolean, previous: PresetStore.Record?)
        local config = if layerOnly then app.Model.Config else app.Model.Project
        if layerOnly and app.Model.Project.Clip ~= nil then
            assert(app.Model.SelectedId, "Select layers to save a layer preset")
            config = { Version = 2, Clip = app.Model.Project.Clip, Layers = S.Clone(app.Model:SelectedLayers()) }
        end
        local record: PresetStore.Record = app.Store:Save(name.Text, config, previous)
        refreshRecords()
        select({ Name = record.Name, Record = record })
        render()
        status("Saved reusable preset " .. record.Name .. ". Your project file is unchanged.")
    end
    W.IconButton(scope, right, "Save project as preset", "Save", function()
        app:Try(function()
            save(false, nil)
        end)
    end, { Name = "SaveNewProjectPreset", Position = UDim2.fromOffset(0, 216), Size = UDim2.new(1, 0, 0, 32) })
    W.IconButton(scope, right, "Save selected layers as preset", "SaveCopy", function()
        app:Try(function()
            save(true, nil)
        end)
    end, { Name = "SaveNewLayerPreset", Position = UDim2.fromOffset(0, 256), Size = UDim2.new(1, 0, 0, 32) })
    W.Text(scope, right, "Manage selected personal preset", {
        Position = UDim2.fromOffset(0, 304),
        Size = UDim2.new(1, 0, 0, 24),
        Font = Enum.Font.SourceSansBold
    })
    W.Button(scope, right, "Rename", function()
        app:Try(function()
            assert(selected.Record, "Select a personal preset; built-in templates are read-only")
            local record: PresetStore.Record = app.Store:Save(name.Text, chosen(), selected.Record)
            refreshRecords()
            select({ Name = record.Name, Record = record })
            render()
            status("Renamed reusable preset " .. record.Name)
        end)
    end, { Name = "RenamePreset", Position = UDim2.fromOffset(0, 340), Size = UDim2.fromOffset(106, 32) })
    W.Button(scope, right, "Replace from project", function()
        app:Try(function()
            assert(selected.Record, "Select a personal preset to replace")
            local record = selected.Record
            local proposed = name.Text
            local config = S.Clone(app.Model.Project)
            app:Confirm("Replace the saved template '" .. record.Name .. "' with your current project?", function()
                app:Try(function()
                    app.Store:Save(proposed, config, record)
                    app:OpenPresets("Manage")
                    status("Replaced reusable preset " .. proposed)
                end)
            end, "Replace preset")
        end)
    end, { Name = "ReplacePreset", Position = UDim2.fromOffset(116, 340), Size = UDim2.new(1, -116, 0, 32) })
    W.IconButton(scope, right, "Delete selected preset", "Delete", function()
        app:Try(function()
            assert(selected.Record, "Select a personal preset to delete")
            local record = selected.Record
            app:Confirm(
                "Delete the reusable template '" .. record.Name .. "'? Existing projects keep their own copies.",
                function()
                    app:Try(function()
                        app.Store:Delete(record)
                        app:OpenPresets("Manage")
                        status("Deleted reusable preset " .. record.Name)
                    end)
                end,
                "Delete preset"
            )
        end)
    end, {
        Name = "DeletePreset",
        Position = UDim2.fromOffset(0, 382),
        Size = UDim2.new(1, 0, 0, 32),
        TextColor3 = C.Error
    })
    local function use(add)
        local config = chosen()
        if add then
            app.Model:Add(config, selected.Name)
            app:CloseModal()
            status("Added layers from " .. selected.Name)
        else
            app:RequestLoad(if selected.Name == "Blank" then "Untitled" else selected.Name, config, nil)
        end
    end
    W.IconButton(
        scope,
        right,
        if mode == "Add" then "Add to current project" else "Create project from template",
        "New",
        function()
            app:Try(function()
                use(mode == "Add")
            end)
        end,
        {
            Name = "UseSelectedPreset",
            Position = UDim2.fromOffset(0, 102),
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = C.Accent,
            TextColor3 = C.Background
        }
    )
    W.IconButton(scope, body, "Refresh presets", "Replay", function()
        refreshRecords()
        render()
    end, { Position = UDim2.new(0, 0, 1, -34), Size = UDim2.fromOffset(300, 32) })
    local starters: { Selection } = {
        selected,
        {
            Name = "Sparkle rise",
            Config = Presets.IdleSparkles("rbxasset://textures/sparkle.png"),
            Description = "Gentle upward drift."
        },
        {
            Name = "Sweeping arc",
            Config = Presets.FeatherSweep("rbxasset://textures/sparkle.png"),
            Description = "Curved burst with flutter."
        },
        {
            Name = "Pulse",
            Config = Presets.ShinePulse("rbxasset://textures/sparkle.png"),
            Description = "A slow expanding pulse."
        },
        {
            Name = "Flowing trail",
            Config = Presets.FlowingTrail("rbxassetid://11331510551"),
            Description = "One permanent ribbon with a flowing texture and fixed gradient. Use Lifetime mode Expire for a finite effect. Requires Sibling ZIndexBehavior."
        }
    }
    render = function()
        if listScope then
            Fusion.doCleanup(listScope)
        end
        listScope = Fusion.innerScope(scope)
        W.List(listScope, list, 4)
        local order = 0
        local query = search.Text:lower()
        local function heading(text)
            order += 1
            W.Text(listScope, list, text, {
                LayoutOrder = order,
                Size = UDim2.new(1, 0, 0, 26),
                TextColor3 = C.Muted,
                Font = Enum.Font.SourceSansBold
            })
        end
        local function item(entry: Selection)
            if query ~= "" and not entry.Name:lower():find(query, 1, true) then
                return
            end
            order += 1
            W.Button(listScope, list, entry.Name, function()
                app:Try(function()
                    select(entry)
                end)
            end, {
                LayoutOrder = order,
                Size = UDim2.new(1, 0, 0, 34),
                TextTruncate = Enum.TextTruncate.AtEnd
            })
        end
        heading("Built-in templates")
        for _, entry in starters do
            item(entry)
        end
        heading("Personal presets")
        for _, record in records do
            item({ Name = record.Name, Record = record })
        end
        if #records == 0 then
            order += 1
            W.Text(listScope, list, "Use the Save buttons to create your first preset.", {
                LayoutOrder = order,
                Size = UDim2.new(1, 0, 0, 64),
                TextWrapped = true,
                TextColor3 = C.Muted
            })
        end
    end
    const searchConnection = search:GetPropertyChangedSignal("Text"):Connect(function()
        app.PresetSearch = search.Text
        app:MarkSessionDirty()
        render()
    end)
    table.insert(scope, searchConnection)
    refreshRecords()
    select(selected)
    name.Text = app.Name
    render()
end
