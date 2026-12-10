local Fusion = require(script.Parent.Dependencies).Fusion
local W = require(script.Parent.Widgets)
local Project = require(script.Parent.ProjectConfigs)
local C = W.Colors

return function(app)
    local scope, body = app:Modal("Project configs", 850, 630)
    local kind = "Master"
    local entries = {}
    local listScope = nil
    local masters = W.Button(scope, body, "Private masters", function() end, {
        Size = UDim2.fromOffset(144, 32),
        Name = "MasterConfigsTab"
    })
    local runtime = W.Button(scope, body, "In game", function() end, {
        Position = UDim2.fromOffset(152, 0),
        Size = UDim2.fromOffset(100, 32),
        Name = "RuntimeConfigsTab"
    })
    local search = W.SearchBox(scope, body, "", {
        Position = UDim2.fromOffset(264, 0),
        Size = UDim2.new(1, -366, 0, 32),
        PlaceholderText = "Search config keys...",
        Name = "ProjectConfigSearch"
    })
    local location = W.Text(scope, body, "", {
        Position = UDim2.fromOffset(0, 44),
        Size = UDim2.new(1, 0, 0, 44),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextWrapped = true
    })
    local list = W.Scroll(scope, body, { Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 1, -208) })
    local function render()
        if listScope then
            Fusion.doCleanup(listScope)
        end
        listScope = Fusion.innerScope(scope)
        W.List(listScope, list, 7)
        local query = search.Text:lower()
        local shown = 0
        for _, entry in entries do
            if query ~= "" and not entry.Key:lower():find(query, 1, true) then
                continue
            end
            shown += 1
            local row = W.Button(listScope, list, "", function()
                app:Try(function()
                    app:LoadProject(entry.Module)
                end)
            end, { Size = UDim2.new(1, 0, 0, 68), LayoutOrder = shown, Name = "ProjectConfigRow" })
            W.Text(listScope, row, entry.Key, {
                Position = UDim2.fromOffset(12, 6),
                Size = UDim2.new(1, -88, 0, 24),
                Font = Enum.Font.SourceSansSemibold,
                TextSize = 13,
                TextTruncate = Enum.TextTruncate.AtEnd
            })
            W.Text(
                listScope,
                row,
                if entry.Paired
                    then "Linked master + game copy / Save updates both"
                    else if kind == "Master"
                        then "Private config / not linked to a game copy"
                        else "Game config / edits save to this module",
                {
                    Position = UDim2.fromOffset(12, 36),
                    Size = UDim2.new(1, -88, 0, 24),
                    TextSize = 10,
                    TextColor3 = C.Muted,
                    TextTruncate = Enum.TextTruncate.AtEnd
                }
            )
            W.Text(listScope, row, "Edit", {
                Position = UDim2.new(1, -62, 0, 18),
                Size = UDim2.fromOffset(48, 24),
                TextColor3 = C.Accent,
                TextXAlignment = Enum.TextXAlignment.Center
            })
        end
        if shown == 0 then
            W.Text(
                listScope,
                list,
                if query ~= ""
                    then "No matching configs."
                    else if kind == "Master"
                        then "Export > Save config creates a private master here."
                        else "Export > Use in game adds a config to the runtime registry.",
                { Size = UDim2.new(1, -12, 0, 64), TextSize = 12, TextColor3 = C.Muted, TextWrapped = true }
            )
        end
    end
    local function refresh()
        local issues
        entries, issues = Project.List(kind)
        location.Text = if kind == "Master"
            then "ServerStorage.UIParticleStudio.UIParticleExports / folders are supported"
            else "FusionPackage.Components.UIParticles.Configs / load a config to edit it"
        if #issues > 0 then
            location.Text ..= " / " .. #issues .. " non-config or unreadable modules skipped"
        end
        W.SetColor(masters, "BackgroundColor3", if kind == "Master" then C.Border else C.Raised)
        W.SetColor(runtime, "BackgroundColor3", if kind == "Runtime" then C.Border else C.Raised)
        render()
    end
    table.insert(
        scope,
        masters.Activated:Connect(function()
            kind = "Master"
            app:Try(refresh)
        end)
    )
    table.insert(
        scope,
        runtime.Activated:Connect(function()
            kind = "Runtime"
            app:Try(refresh)
        end)
    )
    table.insert(scope, search:GetPropertyChangedSignal("Text"):Connect(render))
    W.IconButton(scope, body, "Refresh", "Replay", function()
        app:Try(refresh)
    end, { Position = UDim2.new(1, -94, 0, 0), Size = UDim2.fromOffset(94, 32) })
    W.Text(
        scope,
        body,
        "Config files are loaded directly from the editor source. Changes in other scripts are checked before saving.",
        {
            Position = UDim2.new(0, 0, 1, -96),
            Size = UDim2.new(1, 0, 0, 48),
            TextWrapped = true,
            TextColor3 = C.Muted,
            TextSize = 11
        }
    )
    W.IconButton(scope, body, "Open selected module", "Import", function()
        app:Try(function()
            local selected = game:GetService("Selection"):Get()
            assert(#selected == 1 and selected[1]:IsA("ModuleScript"), "Select one config ModuleScript in Explorer")
            app:LoadProject(selected[1])
        end)
    end, { Position = UDim2.new(0, 0, 1, -32), Size = UDim2.new(0.5, -6, 0, 32), Name = "OpenSelectedConfig" })
    W.IconButton(scope, body, "Reload current config", "Replay", function()
        app:Try(function()
            assert(app.ConfigLink, "Load a project config first")
            app:LoadProject(app.ConfigLink.Target.Module)
        end)
    end, { Position = UDim2.new(0.5, 6, 1, -32), Size = UDim2.new(0.5, -6, 0, 32), Name = "ReloadCurrentConfig" })
    app:Try(refresh)
end
