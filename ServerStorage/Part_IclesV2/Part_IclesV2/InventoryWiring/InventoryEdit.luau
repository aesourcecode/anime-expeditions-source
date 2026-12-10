--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The Edit menu of the multi-select strip: changes every selected local texture at once.
      Grid      typed and confirmed with Enter: "4", "4x4" or "3x2" sets the grid, "0" clears it.
      Filters   one row per custom filter (Modules/LocalFilters), ticked when every selected
                texture is in it. A click puts all of them in, or takes all of them out when
                ticked. The last row makes a new filter and puts the selection into it.
    initEdit(ctx, button, parts, hooks) -> { open, close, refresh, toggleFilter }
        open and toggleFilter(name) are what a click on the button and on a filter's row does
      parts: Modules/UIBuilder/InventoryLayout/EditMenu.build
      hooks.textures() -> the selected local textures
      hooks.changed(entries)  after any change: the caller redraws the grid, the Filters menu
                              and the details of an entry that is open
    Mutates the stored inventory through LocalInventoryData and LocalFilters only.
]]

local GridText = require(script.Parent.GridText)
local LocalFilters = require(script.Parent.Parent.Modules.LocalFilters)
local EditMenu = require(script.Parent.Parent.Modules.UIBuilder.InventoryLayout.EditMenu)

-- EditMenu's hint for the field, put back after an answer.
local GRID_PLACEHOLDER = "4, 3x2 or 0 for none"
-- How long the Grid field shows what was done.
local ANSWER_SECONDS = 2.5
local TICK = "  \u{2713}"

return function(ctx, button, parts, hooks)
    local Connections = ctx.Connections
    local LocalInventoryData = ctx.LocalInventoryData
    local menu = parts.menu
    local gridBox = parts.gridBox
    local answerGeneration = 0

    local function ids(entries)
        local list = table.create(#entries)
        for index, entry in ipairs(entries) do
            list[index] = entry.id
        end
        return list
    end

    -- Shows `text` where the field's hint is, then the hint again.
    local function answer(text)
        answerGeneration += 1
        local generation = answerGeneration
        gridBox.Text = ""
        gridBox.PlaceholderText = text
        task.delay(ANSWER_SECONDS, function()
            if generation == answerGeneration and gridBox.Parent then
                gridBox.PlaceholderText = GRID_PLACEHOLDER
            end
        end)
    end

    local buildRows

    local function applyGrid()
        local entries = hooks.textures()
        if #entries == 0 then
            return
        end
        local valid, columns, rows = GridText.parse(gridBox.Text)
        if not valid then
            answer("Not a grid: " .. gridBox.Text)
            return
        end
        LocalInventoryData.beginBatch()
        for _, entry in ipairs(entries) do
            LocalInventoryData.setTextureGrid(entry.id, columns, rows)
        end
        LocalInventoryData.endBatch()
        if columns then
            answer(#entries .. " set to " .. GridText.label(columns, rows))
        else
            answer(#entries .. " set to no grid")
        end
        hooks.changed(entries)
    end

    local function toggleFilter(name)
        local entries = hooks.textures()
        local selected = ids(entries)
        if LocalFilters.holdsAll(name, selected) then
            LocalFilters.take(name, selected)
        else
            LocalFilters.add(name, selected)
        end
        buildRows()
        hooks.changed(entries)
    end

    function buildRows()
        Connections:removePrefix("InvEditRow_")
        for _, child in ipairs(parts.list:GetChildren()) do
            if child:IsA("TextButton") then
                child:Destroy()
            end
        end
        local selected = ids(hooks.textures())
        local names = LocalFilters.names()
        for index, name in ipairs(names) do
            local ticked = LocalFilters.holdsAll(name, selected)
            local row = parts.makeRow("Filter" .. index, ticked and (name .. TICK) or name, index)
            Connections["InvEditRow_" .. index] = row.Activated:Connect(function()
                toggleFilter(name)
            end)
        end

        local newRow = parts.makeRow("NewFilter", "+ New filter", #names + 1)
        local input = EditMenu.makeInput(newRow, "Filter name, then Enter")
        Connections["InvEditRow_New"] = newRow.Activated:Connect(function()
            input.Text = ""
            input.Visible = true
            input:CaptureFocus()
        end)
        Connections["InvEditRow_NewInput"] = input.FocusLost:Connect(function(enterPressed)
            input.Visible = false
            if not enterPressed then
                return
            end
            local created = LocalFilters.create(input.Text)
            if not created then
                newRow.Text = "+ New filter (name taken or empty)"
                return
            end
            local entries = hooks.textures()
            LocalFilters.add(created, ids(entries))
            buildRows()
            hooks.changed(entries)
        end)
    end

    local function close()
        menu.Visible = false
    end

    local function open()
        gridBox.Text = ""
        gridBox.PlaceholderText = GRID_PLACEHOLDER
        buildRows()
        parts.place()
        menu.Visible = true
    end

    Connections["InvEditOpen"] = button.Activated:Connect(function()
        if menu.Visible then
            close()
        else
            open()
        end
    end)
    Connections["InvEditGrid"] = gridBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            applyGrid()
        end
    end)

    local function refresh()
        if menu.Visible then
            buildRows()
        end
    end

    return { open = open, close = close, refresh = refresh, toggleFilter = toggleFilter }
end
