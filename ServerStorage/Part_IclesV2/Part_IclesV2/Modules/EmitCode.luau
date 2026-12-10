--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    EmitCode  -  the Emit Code tool: the script lines that emit what is selected, and their Run.
      EmitCode.expression(instance, kept?) -> text?, shared: a Luau expression that gives `instance`
        in the place as it stands (nil outside the place); shared lists the steps whose name several
        siblings carry ({ holder, name, count }); kept keeps the counts between calls
      EmitCode.outermost(items) -> items       the items no other item of the list holds
      EmitCode.generate(items) -> text         the whole snippet
      EmitCode.wire(ctx, UI, Connections, deps)   the panel; deps: Part, Utility, runtime (ModuleScript)
    A step is written by name only when that name gives this very child. A name that is also a member
    of the parent (Size, Name, PrimaryPart) goes through FindFirstChild; a child that is not the first
    of its name is taken by place: GetChildren()[2]. The snippet stays short, with what it emits at
    the top: the panel's box does not scroll.
]]

local EmitCode = {}

local KEYWORDS = {}
for word in
    string.gmatch(
        "and break do else elseif end false for function if in local nil not or repeat return then true until while",
        "%a+"
    )
do
    KEYWORDS[word] = true
end

local ESCAPES = { ["\\"] = "\\\\", ['"'] = '\\"', ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local HEADER = table.concat({
    'local Part_Icles = require(game.ReplicatedStorage:WaitForChild("Part_Icles"))',
    "Part_Icles:Activate()",
    ""
}, "\n")

local EMPTY = "-- Select items to generate emit code"
-- A snippet names this many shared names; the rest are summed up in one line.
local MOST_SHARED_LINES = 4

local function isIdentifier(name)
    return string.match(name, "^[%a_][%w_]*$") ~= nil and not KEYWORDS[name]
end

-- A Luau string literal that holds `text` exactly.
local function quoted(text)
    local escaped = string.gsub(text, '[%c"\\]', function(character)
        return ESCAPES[character] or string.format("\\%03d", string.byte(character))
    end)
    return '"' .. escaped .. '"'
end

-- What indexing `parent` with `name` gives in a script: a member first, then a child.
local function indexed(parent, name)
    local found, value = pcall(function()
        return parent[name]
    end)
    if found then
        return value
    end
    return nil
end

-- A holder's children: how many carry each name, and each child's place among them all.
local function census(holder, kept)
    local known = kept[holder]
    if known then
        return known
    end
    known = { count = {}, place = {} }
    for index, child in ipairs(holder:GetChildren()) do
        local name = child.Name
        known.count[name] = (known.count[name] or 0) + 1
        known.place[child] = index
    end
    kept[holder] = known
    return known
end

-- The expression for a service, or nil for a child of the place that is not one. A
-- service keeps the short game.Name while that name gives it; a renamed one is asked for
-- by its class.
local function serviceText(instance)
    if instance == workspace then
        return "workspace"
    end
    local found, service = pcall(game.FindService, game, instance.ClassName)
    if not found or service ~= instance then
        return nil
    end
    local name = instance.Name
    if isIdentifier(name) and indexed(game, name) == instance then
        return "game." .. name
    end
    return "game:GetService(" .. quoted(instance.ClassName) .. ")"
end

-- One step down from `holder` to `child`, the child at `place` among the holder's
-- children.
local function step(holderText, holder, child, place)
    local name = child.Name
    if indexed(holder, name) == child then
        if isIdentifier(name) then
            return holderText .. "." .. name
        end
        return holderText .. "[" .. quoted(name) .. "]"
    end
    if holder:FindFirstChild(name) == child then
        return holderText .. ":FindFirstChild(" .. quoted(name) .. ")"
    end
    return string.format("%s:GetChildren()[%d]", holderText, place)
end

function EmitCode.expression(instance, kept)
    kept = kept or {}
    local chain = {}
    local current = instance
    while current and current ~= game do
        table.insert(chain, 1, current)
        current = current.Parent
    end
    if current ~= game then
        return nil, {}
    end
    local shared = {}
    local text = "game"
    local holder = game
    for index, child in ipairs(chain) do
        local service = index == 1 and serviceText(child) or nil
        if service then
            text = service
        else
            local known = census(holder, kept)
            local count = known.count[child.Name] or 1
            if count > 1 then
                table.insert(shared, { holder = text, name = child.Name, count = count })
            end
            text = step(text, holder, child, known.place[child] or 1)
        end
        holder = child
    end
    return text, shared
end

function EmitCode.outermost(items)
    local listed = {}
    for _, item in ipairs(items) do
        listed[item] = true
    end
    local outer = {}
    for _, item in ipairs(items) do
        local held = false
        local parent = item.Parent
        while parent and parent ~= game do
            if listed[parent] then
                held = true
                break
            end
            parent = parent.Parent
        end
        if not held then
            table.insert(outer, item)
        end
    end
    return outer
end

local function sharedLines(shared)
    local lines = {}
    local seen = {}
    local left = 0
    for _, entry in ipairs(shared) do
        local key = entry.holder .. "\0" .. entry.name
        if not seen[key] then
            seen[key] = true
            if #lines < MOST_SHARED_LINES then
                table.insert(
                    lines,
                    string.format("-- %s has %d children named %s.", entry.holder, entry.count, quoted(entry.name))
                )
            else
                left += 1
            end
        end
    end
    if #lines == 0 then
        return lines
    end
    if left > 0 then
        table.insert(lines, string.format("-- %d more names are shared in the same way.", left))
    end
    table.insert(lines, "-- Shared names are told apart by order here.")
    table.insert(lines, "-- A running game does not promise that order:")
    table.insert(lines, "-- give each a name of its own.")
    return lines
end

function EmitCode.generate(items)
    local kept = {}
    local expressions = {}
    local shared = {}
    local notes = {}
    for _, item in ipairs(items) do
        local text, itemShared = EmitCode.expression(item, kept)
        if text then
            table.insert(expressions, text)
            table.move(itemShared, 1, #itemShared, #shared + 1, shared)
        else
            table.insert(notes, string.format("-- %s is not in the place.", quoted(item.Name)))
        end
    end
    if #expressions == 0 then
        return EMPTY
    end

    local lines = { HEADER }
    if #expressions == 1 then
        table.insert(lines, "local VFX = " .. expressions[1])
        table.insert(lines, "Part_Icles:AbsoluteEmit(VFX)")
    else
        table.insert(lines, "local VFX = {")
        for _, text in ipairs(expressions) do
            table.insert(lines, "    " .. text .. ",")
        end
        table.insert(lines, "}")
        table.insert(lines, "for _, item in VFX do")
        table.insert(lines, "    Part_Icles:AbsoluteEmit(item)")
        table.insert(lines, "end")
    end
    -- Notes go last: the box shows the top of the snippet.
    for _, line in ipairs(sharedLines(shared)) do
        table.insert(notes, line)
    end
    if #notes > 0 then
        table.insert(lines, "")
        for _, line in ipairs(notes) do
            table.insert(lines, line)
        end
    end
    return table.concat(lines, "\n")
end

-- Mutates: the box's text, and on Run the place (it emits). Refreshed by the selection
-- handler (ctx._refreshEmitCode) and by the panel being shown.
function EmitCode.wire(ctx, UI, Connections, deps)
    local selection = ctx.Selection
    local Part = deps.Part
    -- What the box names now; Run emits exactly these.
    local named = {}

    local function refresh()
        if not UI.EmitCodePanel or not UI.EmitCodePanel.Visible then
            return
        end
        -- A selected RenderTemplate, config or other inner part of a part-icle stands for
        -- the part-icle.
        named = EmitCode.outermost(ctx.sel.redirectInternals(selection:Get()))
        UI.EmitCodeBox.Text = EmitCode.generate(named)
    end
    ctx._refreshEmitCode = refresh

    if UI.EmitCodeRun then
        Connections["EmitCodeRun"] = UI.EmitCodeRun.Activated:Connect(function()
            for _, item in ipairs(named) do
                if item:IsDescendantOf(game) then
                    Part:AbsoluteEmit(item)
                end
            end
        end)
    end

    if UI.EmitCodeCopy then
        Connections["EmitCodeCopy"] = UI.EmitCodeCopy.Activated:Connect(function()
            UI.EmitCodeBox.TextEditable = true
            UI.EmitCodeBox:CaptureFocus()
            UI.EmitCodeBox.SelectionStart = 1
            UI.EmitCodeBox.CursorPosition = #UI.EmitCodeBox.Text + 1
            UI.EmitCodeCopy.Text = "Selected!"
            task.delay(1.5, function()
                if UI.EmitCodeCopy then
                    UI.EmitCodeCopy.Text = "Select All"
                end
                if UI.EmitCodeBox then
                    UI.EmitCodeBox.TextEditable = false
                end
            end)
        end)
    end

    if UI.EmitCodePanel then
        Connections["EmitCodeVis"] = UI.EmitCodePanel:GetPropertyChangedSignal("Visible"):Connect(function()
            if not UI.EmitCodePanel.Visible then
                return
            end
            -- The snippet runs against this plugin's runtime: the copy in
            -- ReplicatedStorage is replaced when it differs.
            deps.Utility.replaceRuntimeModule(deps.runtime, game:GetService("ReplicatedStorage"), true)
            refresh()
        end)
    end
end

return EmitCode
