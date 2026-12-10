--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Bindings  -  ShortcutKey storage layer

    Loads, checks and saves the shortcut settings, all under the one plugin setting "Shortcuts"
    (SetSetting fails silently on keys with a period or backslash).
      { version = 2, overlayEnabled = true, leaderKey = "P" | false,
        bindings = { [actionId] = {key = KeyCode name, ctrl, alt, shift, meta} },
        unbound = { [actionId] = true } }  -- direct actions whose default the user removed
    A combo is stored as a key and four modifier flags; text is for display only.
    Chords fire while the leader key is held, or on their key alone with no leader. Direct actions
    (`direct = true` in the catalog) always fire on their key alone and start on their `default`;
    every other action starts unbound. load() drops bindings of unknown or unimplemented actions.
      load(plugin, ActionCatalog), save(plugin, settings), fresh(ActionCatalog), reset(settings, ActionCatalog)
      isValidCombo, isValidLeader, getLeaderKey, comboKey, keyLabel, formatCombo(combo, isMac, leader)
      findOwner, assign, clear, normalize, isDirect
]]

local Log = require(script.Parent.Parent.Part.Log)

local Bindings = {}

-- Settings saved before version 2 are migrated on load.
Bindings.VERSION = 2

-- Version 1 default chords: load() clears a saved binding that still equals one.
local OLD_DEFAULTS_V1 = {
    { actionId = "ToggleUI", combo = { key = "P", ctrl = true, alt = true, shift = false, meta = false } },
    { actionId = "ToggleInventory", combo = { key = "I", ctrl = true, alt = false, shift = true, meta = false } },
    { actionId = "ToggleProperties", combo = { key = "R", ctrl = true, alt = false, shift = true, meta = false } },
    { actionId = "ToggleUI", combo = { key = "P", ctrl = false, alt = false, shift = false, meta = false } },
    { actionId = "ToggleInventory", combo = { key = "I", ctrl = false, alt = false, shift = false, meta = false } },
    { actionId = "ToggleProperties", combo = { key = "R", ctrl = false, alt = false, shift = false, meta = false } }
}

Bindings.DEFAULTS = {}
Bindings.SUGGESTED = {}

-- A modifier alone is never a key: it would fire on a plain Ctrl press.
local MODIFIER_ONLY_KEYS = {
    LeftControl = true,
    RightControl = true,
    LeftAlt = true,
    RightAlt = true,
    LeftShift = true,
    RightShift = true,
    LeftMeta = true,
    RightMeta = true,
    LeftSuper = true,
    RightSuper = true
}

Bindings.DEFAULT_LEADER = "P"

-- The leader's KeyCode name, or false for none.
function Bindings.getLeaderKey(settings)
    if type(settings) ~= "table" then
        return Bindings.DEFAULT_LEADER
    end
    local lk = settings.leaderKey
    if lk == false then
        return false
    end
    if type(lk) == "string" and lk ~= "" then
        return lk
    end
    return Bindings.DEFAULT_LEADER
end

-- -> the cleaned leader (string or false), and whether it was valid.
function Bindings.isValidLeader(lk)
    if lk == false then
        return false, true
    end
    if type(lk) ~= "string" or lk == "" then
        return nil, false
    end
    if MODIFIER_ONLY_KEYS[lk] then
        return nil, false
    end
    local ok, kc = pcall(function()
        return Enum.KeyCode[lk]
    end)
    if not ok or kc == nil then
        return nil, false
    end
    return lk, true
end

function Bindings.isValidCombo(combo)
    if type(combo) ~= "table" then
        return false
    end
    if type(combo.key) ~= "string" or combo.key == "" then
        return false
    end
    if type(combo.ctrl) ~= "boolean" then
        return false
    end
    if type(combo.alt) ~= "boolean" then
        return false
    end
    if type(combo.shift) ~= "boolean" then
        return false
    end
    if type(combo.meta) ~= "boolean" then
        return false
    end
    if MODIFIER_ONLY_KEYS[combo.key] then
        return false
    end
    -- A bare key (plain "I") is allowed. Enum.KeyCode raises on an unknown name, hence
    -- the pcall.
    local ok, kc = pcall(function()
        return Enum.KeyCode[combo.key]
    end)
    if not ok or kc == nil then
        return false
    end
    return true
end

-- A string key for a combo, modifiers always in one order: equal combos give equal keys.
function Bindings.comboKey(combo)
    return string.format(
        "%s+%s+%s+%s+%s",
        combo.ctrl and "C" or "_",
        combo.alt and "A" or "_",
        combo.shift and "S" or "_",
        combo.meta and "M" or "_",
        combo.key
    )
end

-- Punctuation keys read better as the character they type than as their KeyCode name.
local KEY_LABELS = {
    Slash = "/",
    BackSlash = "\\",
    Equals = "=",
    Minus = "-",
    Plus = "+",
    Period = ".",
    Comma = ",",
    Semicolon = ";",
    Quote = "'",
    Backquote = "`",
    LeftBracket = "[",
    RightBracket = "]"
}

function Bindings.keyLabel(key)
    return KEY_LABELS[key] or key
end

-- "P + I", "T + Shift+T", or "Ctrl+I" with no leader. A binding stores the chord alone;
-- the leader is added for display.
function Bindings.formatCombo(combo, isMac, leader)
    if not combo then
        return "(unbound)"
    end
    local parts = {}
    if combo.ctrl then
        table.insert(parts, "Ctrl")
    end
    if combo.alt then
        table.insert(parts, "Alt")
    end
    if combo.shift then
        table.insert(parts, "Shift")
    end
    if combo.meta then
        table.insert(parts, isMac and "Cmd" or "Win")
    end
    table.insert(parts, Bindings.keyLabel(combo.key))
    local chord = table.concat(parts, "+")
    if leader == false then
        return chord
    end
    local lk = (type(leader) == "string" and leader ~= "") and leader or Bindings.DEFAULT_LEADER
    return lk .. " + " .. chord
end

-- Loads and checks against the catalog. No setting or a newer version gives fresh
-- settings; an older version is migrated first; unknown, unimplemented or malformed
-- bindings are dropped with a warning; normalize() then settles duplicates and defaults.
function Bindings.load(plugin, ActionCatalog)
    local raw = plugin:GetSetting("Shortcuts")
    if type(raw) ~= "table" then
        return Bindings.fresh(ActionCatalog)
    end
    -- A hand-edited version can be a string, a table or NaN, and comparing it would
    -- throw.
    local rawVersion = tonumber(raw.version)
    if rawVersion ~= rawVersion then
        rawVersion = nil
    end -- NaN guard
    if rawVersion and rawVersion > Bindings.VERSION then
        Log.warn(
            "[Part-Icles Shortcuts] settings version unsupported (saved="
                .. tostring(raw.version)
                .. ", current="
                .. Bindings.VERSION
                .. "); using defaults"
        )
        return Bindings.fresh(ActionCatalog)
    end
    -- A saved TogglePlugin chord moves to ToggleUI, before the checks.
    if type(raw.bindings) == "table" and raw.bindings.TogglePlugin and not raw.bindings.ToggleUI then
        raw.bindings.ToggleUI = raw.bindings.TogglePlugin
        raw.bindings.TogglePlugin = nil
    end
    -- A saved ToggleAnimateLoop chord moves to ToggleEnable (which covers both modes)
    -- when that is free.
    if type(raw.bindings) == "table" and raw.bindings.ToggleAnimateLoop then
        if not raw.bindings.ToggleEnable then
            raw.bindings.ToggleEnable = raw.bindings.ToggleAnimateLoop
        else
            Log.warn(
                "[Part-Icles Shortcuts] ToggleAnimateLoop binding dropped  -  ToggleEnable already bound (which now covers both modes)"
            )
        end
        raw.bindings.ToggleAnimateLoop = nil
    end
    -- Bindings still on a version 1 default are cleared; the user's own chords stay.
    if type(raw.bindings) == "table" and (not rawVersion or rawVersion < 2) then
        for _, entry in ipairs(OLD_DEFAULTS_V1) do
            local current = raw.bindings[entry.actionId]
            if
                current
                and Bindings.isValidCombo(current)
                and Bindings.comboKey(current) == Bindings.comboKey(entry.combo)
            then
                raw.bindings[entry.actionId] = nil
            end
        end
    end
    local validated = {}
    if type(raw.bindings) == "table" then
        for actionId, combo in pairs(raw.bindings) do
            local def = ActionCatalog[actionId]
            if not def then
                Log.warn(
                    ("[Part-Icles Shortcuts] binding for unknown action %q ignored; remove via Settings panel"):format(
                        actionId
                    )
                )
            elseif def.implemented ~= true then
                -- Stub actions are never dispatchable, whatever a hand-edited setting
                -- says.
                Log.warn(
                    ("[Part-Icles Shortcuts] binding for unimplemented action %q dropped; rebind via the Settings panel once it ships"):format(
                        actionId
                    )
                )
            elseif not Bindings.isValidCombo(combo) then
                Log.warn(
                    ("[Part-Icles Shortcuts] binding for %q is malformed; falling back to unbound"):format(actionId)
                )
            else
                validated[actionId] = combo
            end
        end
    end
    local unbound = {}
    if type(raw.unbound) == "table" then
        for actionId, marked in pairs(raw.unbound) do
            local def = ActionCatalog[actionId]
            if marked == true and def and def.default then
                unbound[actionId] = true
            end
        end
    end
    -- Always true: no UI turns it off, and false would silence Runtime.
    local overlayEnabled = true
    -- A corrupt leader falls back to the default with a warning.
    local leaderClean, leaderOk = Bindings.isValidLeader(raw.leaderKey)
    if raw.leaderKey ~= nil and not leaderOk then
        Log.warn(
            ("[Part-Icles Shortcuts] invalid leaderKey %q; using default %q"):format(
                tostring(raw.leaderKey),
                Bindings.DEFAULT_LEADER
            )
        )
    end
    if raw.leaderKey == nil then
        leaderClean = Bindings.DEFAULT_LEADER
    end
    if leaderClean == nil then
        leaderClean = Bindings.DEFAULT_LEADER
    end
    local result = {
        version = Bindings.VERSION,
        overlayEnabled = overlayEnabled,
        leaderKey = leaderClean,
        bindings = validated,
        unbound = unbound
    }
    -- Duplicate combos and the direct actions' defaults; needs the leader, so it runs
    -- last.
    Bindings.normalize(result, ActionCatalog)
    -- Saved after a migration so it runs once.
    if rawVersion ~= Bindings.VERSION then
        pcall(Bindings.save, plugin, result)
    end
    return result
end

function Bindings.save(plugin, settings)
    local leader = Bindings.getLeaderKey(settings)
    plugin:SetSetting("Shortcuts", {
        version = Bindings.VERSION,
        overlayEnabled = settings.overlayEnabled ~= false,
        leaderKey = leader,
        bindings = settings.bindings or {},
        unbound = settings.unbound or {}
    })
end

function Bindings._copyDefaults()
    local out = {}
    for k, v in pairs(Bindings.DEFAULTS) do
        out[k] = { key = v.key, ctrl = v.ctrl, alt = v.alt, shift = v.shift, meta = v.meta }
    end
    return out
end

local function copyCombo(combo)
    return { key = combo.key, ctrl = combo.ctrl, alt = combo.alt, shift = combo.shift, meta = combo.meta }
end

-- True for a catalog action that fires on its key alone instead of through the leader.
function Bindings.isDirect(ActionCatalog, actionId)
    if not ActionCatalog or actionId == nil then
        return false
    end
    local def = ActionCatalog[actionId]
    return def ~= nil and def.direct == true
end

-- Which other action owns the combo, or nil. With the catalog and the asking action
-- given, only an action that fires on the same press counts: with a leader set, chords
-- and direct actions do not meet.
function Bindings.findOwner(settings, combo, ActionCatalog, actionId)
    if not Bindings.isValidCombo(combo) then
        return nil
    end
    local target = Bindings.comboKey(combo)
    local oneSpace = ActionCatalog == nil or Bindings.getLeaderKey(settings) == false
    local direct = Bindings.isDirect(ActionCatalog, actionId)
    for otherId, existing in pairs(settings.bindings or {}) do
        if otherId ~= actionId and Bindings.comboKey(existing) == target then
            if oneSpace or Bindings.isDirect(ActionCatalog, otherId) == direct then
                return otherId
            end
        end
    end
    return nil
end

-- The user's own choice for one action.
function Bindings.assign(settings, actionId, combo)
    settings.bindings[actionId] = combo
    if settings.unbound then
        settings.unbound[actionId] = nil
    end
end

-- Removes an action's binding. An action with a default is marked, or the next load would
-- put the default back.
function Bindings.clear(settings, ActionCatalog, actionId)
    settings.bindings[actionId] = nil
    local def = ActionCatalog and ActionCatalog[actionId]
    if def and def.default then
        settings.unbound = settings.unbound or {}
        settings.unbound[actionId] = true
    end
end

-- Settles the bindings after a load or a change of leader. Actions that fire on the same
-- press cannot share a combo: a chord wins over a direct action, then the first id
-- alphabetically. A direct action on the leader's key could never fire and is dropped. A
-- direct action without a binding takes its default unless the user removed it
-- (`unbound`) or the combo is taken.
function Bindings.normalize(settings, ActionCatalog)
    local leader = Bindings.getLeaderKey(settings)
    local ordered = {}
    for actionId in pairs(settings.bindings) do
        table.insert(ordered, actionId)
    end
    table.sort(ordered, function(first, second)
        local firstDirect = Bindings.isDirect(ActionCatalog, first)
        local secondDirect = Bindings.isDirect(ActionCatalog, second)
        if firstDirect ~= secondDirect then
            return secondDirect
        end
        return first < second
    end)

    local saved = settings.bindings
    settings.bindings = {}
    for _, actionId in ipairs(ordered) do
        local combo = saved[actionId]
        local owner = Bindings.findOwner(settings, combo, ActionCatalog, actionId)
        local onLeader = Bindings.isDirect(ActionCatalog, actionId) and combo.key == leader
        if owner then
            Log.warn(("[Part-Icles Shortcuts] duplicate combo: %q wins over %q"):format(owner, actionId))
        elseif not onLeader then
            settings.bindings[actionId] = combo
        end
    end

    settings.unbound = settings.unbound or {}
    local withDefault = {}
    for actionId, def in pairs(ActionCatalog) do
        if def.implemented == true and Bindings.isValidCombo(def.default) then
            table.insert(withDefault, actionId)
        end
    end
    table.sort(withDefault)
    for _, actionId in ipairs(withDefault) do
        local default = ActionCatalog[actionId].default
        local free = settings.bindings[actionId] == nil and not settings.unbound[actionId]
        if free and default.key ~= leader and not Bindings.findOwner(settings, default, ActionCatalog, actionId) then
            settings.bindings[actionId] = copyCombo(default)
        end
    end
end

-- A fresh install: no chords, the direct actions on their defaults.
function Bindings.fresh(ActionCatalog)
    local settings = {
        version = Bindings.VERSION,
        overlayEnabled = true,
        leaderKey = Bindings.DEFAULT_LEADER,
        bindings = Bindings._copyDefaults(),
        unbound = {}
    }
    Bindings.normalize(settings, ActionCatalog)
    return settings
end

-- Puts an existing settings table back to a fresh install's bindings; the leader stays.
function Bindings.reset(settings, ActionCatalog)
    settings.bindings = Bindings._copyDefaults()
    settings.unbound = {}
    Bindings.normalize(settings, ActionCatalog)
end

return Bindings
