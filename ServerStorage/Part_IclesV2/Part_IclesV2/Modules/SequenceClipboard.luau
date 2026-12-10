--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    SequenceClipboard  -  one in-memory clipboard for NumberSequence / ColorSequence values, shared by
    the Shift-click dots menu (PropertyInputsPE) and the Color editor's Copy / Paste (plugins have no
    system clipboard). Only a new copy replaces what it holds, never a change of selection: copying
    from one item to another is what it is for.
]]

local SequenceClipboard = {}

local _entry = nil

function SequenceClipboard.set(value)
    if value == nil then
        _entry = nil
        return
    end
    _entry = { type = typeof(value), value = value }
end

function SequenceClipboard.has(expectedType)
    if not _entry then
        return false
    end
    return expectedType == nil or _entry.type == expectedType
end

function SequenceClipboard.get(expectedType)
    if not SequenceClipboard.has(expectedType) then
        return nil
    end
    return _entry.value
end

function SequenceClipboard.clear()
    _entry = nil
end

return SequenceClipboard
