--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RenameTool: renames every selected object by a pattern. The Rename popup (UIBuilder/RenamePanel)
    opens on Actions.RenameSelection (N), previews the names and gives them in one undo step.
    Tokens, in braces or by their shorthands:
      {name} or $   the object's name now        {n} or *   its number in the order
      {a}  its letter (a ... z, aa, ab ...)       {A}        the same in capitals
      {class}  its ClassName                      {parent}   its parent's name
      \* \$ \{ \\    the character itself; a brace that names no token stays as it is
    Numbers start at Start and go up by Step, zero-padded to Digits.
      RenameTool.ORDERS                           the order dropdown's choices, the first the default
      RenameTool.renamable(instances) -> list     what can be renamed (not the game, not a service)
      RenameTool.order(items, orderName) -> list  a copy in that order (stable)
      RenameTool.names(items, pattern, options) -> { name per item }   options: start, step, digits
      RenameTool.letters(index) -> "a" ... "z", "aa" ...
      RenameTool.apply(items, names) -> renamed   writes the names; one the engine refuses is left
      RenameTool.wire(ctx)                        the popup's behaviour; sets ctx.UI.openRename
]]

local RenameTool = {}

-- The engine keeps a Name to this many characters.
local LONGEST_NAME = 100
RenameTool.ORDERS = { "Selection order", "Explorer order", "Position X", "Position Y", "Position Z", "Name A-Z" }

function RenameTool.renamable(instances)
    local list = {}
    for _, instance in ipairs(instances) do
        if instance ~= game and instance.Parent ~= game then
            table.insert(list, instance)
        end
    end
    return list
end

-- The indices from the game down to the instance, as the Explorer lists its children.
local function treePath(instance)
    local path = {}
    local node = instance
    while node and node.Parent do
        table.insert(path, 1, table.find(node.Parent:GetChildren(), node) or 0)
        node = node.Parent
    end
    return path
end

local function comesFirst(first, second)
    for index = 1, math.min(#first, #second) do
        if first[index] ~= second[index] then
            return first[index] < second[index]
        end
    end
    return #first < #second
end

-- Where an object stands, for the position orders; nil for one with no place.
local function positionOf(instance)
    if instance:IsA("BasePart") then
        return instance.Position
    elseif instance:IsA("Attachment") then
        return instance.WorldPosition
    elseif instance:IsA("Model") then
        return instance:GetPivot().Position
    end
    return nil
end

-- Text and number runs, so "Part2" sorts before "Part10".
local function naturalKey(name)
    local key = {}
    for text, number in string.gmatch(string.lower(name), "(%D*)(%d*)") do
        if text ~= "" then
            table.insert(key, text)
        end
        if number ~= "" then
            table.insert(key, tonumber(number))
        end
    end
    return key
end

local function naturallyFirst(first, second)
    for index = 1, math.min(#first, #second) do
        local a, b = first[index], second[index]
        if a ~= b then
            if type(a) == type(b) then
                return a < b
            end
            return type(a) == "number"
        end
    end
    return #first < #second
end

function RenameTool.order(items, orderName)
    local keyed = {}
    for index, item in ipairs(items) do
        keyed[index] = { item = item, index = index }
    end
    local before
    if orderName == "Explorer order" then
        for _, entry in ipairs(keyed) do
            entry.key = treePath(entry.item)
        end
        before = comesFirst
    elseif orderName == "Name A-Z" then
        for _, entry in ipairs(keyed) do
            entry.key = naturalKey(entry.item.Name)
        end
        before = naturallyFirst
    elseif orderName == "Position X" or orderName == "Position Y" or orderName == "Position Z" then
        local axis = string.sub(orderName, -1)
        for _, entry in ipairs(keyed) do
            local position = positionOf(entry.item)
            entry.key = position and position[axis]
        end
        -- Objects with no place go last.
        before = function(first, second)
            if first == nil or second == nil then
                return first ~= nil
            end
            return first < second
        end
    end
    if before then
        table.sort(keyed, function(first, second)
            if before(first.key, second.key) then
                return true
            end
            if before(second.key, first.key) then
                return false
            end
            return first.index < second.index
        end)
    end
    local ordered = {}
    for index, entry in ipairs(keyed) do
        ordered[index] = entry.item
    end
    return ordered
end

function RenameTool.letters(index)
    local text = ""
    local left = index
    while left > 0 do
        local digit = (left - 1) % 26
        text = string.char(97 + digit) .. text
        left = (left - 1 - digit) // 26
    end
    return text
end

-- A number as the pattern shows it: whole numbers zero-padded, others as they are.
local function numberText(number, digits)
    if number == math.floor(number) then
        local sign = number < 0 and "-" or ""
        return sign .. string.format("%0" .. digits .. "d", math.abs(number))
    end
    return tostring(number)
end

local function expand(pattern, item, index, options)
    local number = (options.start or 1) + (index - 1) * (options.step or 1)
    local tokens = {
        name = item.Name,
        n = numberText(number, options.digits or 1),
        a = RenameTool.letters(index),
        A = string.upper(RenameTool.letters(index)),
        class = item.ClassName,
        parent = item.Parent and item.Parent.Name or ""
    }
    local out = {}
    local at = 1
    local length = #pattern
    while at <= length do
        local char = string.sub(pattern, at, at)
        if char == "\\" and at < length then
            table.insert(out, string.sub(pattern, at + 1, at + 1))
            at += 2
        elseif char == "*" then
            table.insert(out, tokens.n)
            at += 1
        elseif char == "$" then
            table.insert(out, tokens.name)
            at += 1
        elseif char == "{" then
            local close = string.find(pattern, "}", at + 1, true)
            local word = close and string.sub(pattern, at + 1, close - 1)
            if word and tokens[word] then
                table.insert(out, tokens[word])
                at = close + 1
            else
                table.insert(out, char)
                at += 1
            end
        else
            table.insert(out, char)
            at += 1
        end
    end
    return string.sub(table.concat(out), 1, LONGEST_NAME)
end

function RenameTool.names(items, pattern, options)
    local names = {}
    for index, item in ipairs(items) do
        names[index] = expand(pattern, item, index, options)
    end
    return names
end

function RenameTool.apply(items, names)
    local renamed = 0
    for index, item in ipairs(items) do
        local name = names[index]
        -- An instance the engine keeps its name on (a locked one) refuses the write.
        if name and name ~= "" and pcall(function()
            item.Name = name
        end) then
            renamed += 1
        end
    end
    return renamed
end

-- A whole number from a field, or its default when the text is not one.
local function wholeNumber(box, default)
    local value = tonumber(box.Text)
    if value == nil or value ~= value or math.abs(value) > 1e9 then
        return default
    end
    return value
end

function RenameTool.wire(ctx)
    local UI = ctx.UI
    local panel = UI.RenamePanel
    if not panel then
        return
    end
    local Selection = ctx.Selection
    local ChangeHistoryService = ctx.ChangeHistoryService
    local Connections = ctx.Connections
    local UserInputService = game:GetService("UserInputService")
    local state = { items = {}, order = RenameTool.ORDERS[1] }

    local function options()
        return {
            start = wholeNumber(UI.RenameStart, 1),
            step = wholeNumber(UI.RenameStep, 1),
            digits = math.clamp(math.floor(wholeNumber(UI.RenameDigits, 1)), 1, 6)
        }
    end

    local function planned()
        local ordered = RenameTool.order(state.items, state.order)
        return ordered, RenameTool.names(ordered, UI.RenamePattern.Text, options())
    end

    local function refresh()
        local ordered, names = planned()
        local rows = UI.RenamePreviewRows
        -- Every row stays, blank when unused: the popup keeps its height.
        for index, row in ipairs(rows) do
            local item = ordered[index]
            row.Text = item and (item.Name .. "  \u{2192}  " .. names[index]) or ""
        end
        local more = #ordered - #rows
        UI.RenameMore.Text = more > 0 and string.format("and %d more", more) or ""
        UI.RenameTitleCount(#ordered)
    end

    local function take()
        state.items = RenameTool.renamable(Selection:Get())
    end

    -- The key that opened the popup is still down, and a focused field would take its
    -- letter and repeats: the pattern field takes focus once every key is up, a second at
    -- most.
    local function focusWhenKeysUp()
        local waited = 0
        while #UserInputService:GetKeysPressed() > 0 and waited < 1 do
            waited += task.wait()
        end
        if panel.Visible then
            UI.RenamePattern:CaptureFocus()
        end
    end

    local function open()
        take()
        panel.Visible = true
        refresh()
        task.spawn(focusWhenKeysUp)
    end

    local function apply()
        if #state.items == 0 or UI.RenamePattern.Text == "" then
            return
        end
        local ordered, names = planned()
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Rename")
        RenameTool.apply(ordered, names)
        ChangeHistoryService:SetWaypoint("Part-Icles: Rename")
        panel.Visible = false
    end

    UI.openRename = open
    Connections["RenamePattern"] = UI.RenamePattern:GetPropertyChangedSignal("Text"):Connect(refresh)
    Connections["RenameEnter"] = UI.RenamePattern.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            apply()
        end
    end)
    for _, key in ipairs({ "RenameStart", "RenameStep", "RenameDigits" }) do
        Connections[key] = UI[key]:GetPropertyChangedSignal("Text"):Connect(refresh)
    end
    UI.setRenameOrderChanged(function(text)
        state.order = text
        refresh()
    end)
    Connections["RenameApply"] = UI.RenameApply.Activated:Connect(apply)
    Connections["RenameCancel"] = UI.RenameCancel.Activated:Connect(function()
        panel.Visible = false
    end)
    -- The popup follows the selection while it is open.
    Connections["RenameSelection"] = Selection.SelectionChanged:Connect(function()
        if panel.Visible then
            take()
            refresh()
        end
    end)
    return { refresh = refresh, apply = apply, state = state }
end

return RenameTool
