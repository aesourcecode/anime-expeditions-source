--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WorkspaceKeys  -  which key does what in Modules/Workspaces: the bindings, and the test of a
    key press against them.
      WorkspaceKeys.DEFAULTS            { next, send, new, merge, bar } -> combo
      WorkspaceKeys.set(combos, leader) combos: the same names -> combo, a name left out is
                                        unbound; leader: KeyCode name of the shortcut leader, or false
      WorkspaceKeys.setGate(isBlocked)  a function that returns true while the keys must not act
                                        (a shortcut is being captured); nil clears it
      WorkspaceKeys.match(input) -> name or nil
    A combo is { key = KeyCode name, ctrl, alt, shift, meta }, as Shortcuts/Bindings stores it.
    Matching: a press that equals a combo exactly wins. Otherwise a combo without modifiers also
    takes the press with Shift held, as long as Ctrl, Alt and Meta are up and the key is not a
    letter: "=" and "+" are one key. The keypad's plus and minus count as "=" and "-".
    Nothing acts while the leader is held (another shortcut is in progress) or a TextBox has focus.
    Cross-file invariants: Modules/Workspaces calls match() from its own input listener, which
    keeps running while the plugin's UI is toggled off, so the bindings set here outlive the UI.
    Shortcuts/Runtime calls set() on every setup and after every change in the Shortcuts panel;
    the names are the `workspaceKey` fields of the Workspace actions in Modules/Actions.
]]

local UserInputService = game:GetService("UserInputService")

local function combo(key, shift)
    return { key = key, ctrl = false, alt = false, shift = shift == true, meta = false }
end

local ALIASES = { KeypadPlus = "Equals", KeypadMinus = "Minus" }

local WorkspaceKeys = {}

WorkspaceKeys.DEFAULTS = {
    next = combo("Slash"),
    send = combo("Slash", true),
    new = combo("Equals"),
    merge = combo("Minus"),
    bar = combo("H")
}

local combos = WorkspaceKeys.DEFAULTS
local leader = nil
local gate = nil

-- Enum.KeyCode raises on a name it does not have (LeftMeta is missing on some runtimes).
local function keyCode(name)
    local found, code = pcall(function()
        return Enum.KeyCode[name]
    end)
    if found then
        return code
    end
    return nil
end

local function eitherDown(leftName, rightName)
    local left = keyCode(leftName)
    local right = keyCode(rightName)
    if left and UserInputService:IsKeyDown(left) then
        return true
    end
    return right ~= nil and UserInputService:IsKeyDown(right)
end

function WorkspaceKeys.set(newCombos, leaderName)
    combos = newCombos
    leader = nil
    if type(leaderName) == "string" then
        leader = keyCode(leaderName)
    end
end

function WorkspaceKeys.setGate(isBlocked)
    gate = isBlocked
end

function WorkspaceKeys.match(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then
        return nil
    end
    if UserInputService:GetFocusedTextBox() then
        return nil
    end
    if gate and gate() then
        return nil
    end
    if leader and UserInputService:IsKeyDown(leader) then
        return nil
    end

    local key = ALIASES[input.KeyCode.Name] or input.KeyCode.Name
    local ctrl = eitherDown("LeftControl", "RightControl")
    local alt = eitherDown("LeftAlt", "RightAlt")
    local shift = eitherDown("LeftShift", "RightShift")
    local meta = eitherDown("LeftMeta", "RightMeta")
    -- Letter keys are named by one character; Shift with a letter is a different
    -- shortcut.
    local shiftIsSameKey = #key > 1 and not (ctrl or alt or meta)

    local loose = nil
    for name, bound in pairs(combos) do
        if bound.key == key then
            if bound.ctrl == ctrl and bound.alt == alt and bound.shift == shift and bound.meta == meta then
                return name
            end
            local bare = not (bound.ctrl or bound.alt or bound.shift or bound.meta)
            if bare and shiftIsSameKey then
                loose = name
            end
        end
    end
    return loose
end

return WorkspaceKeys
