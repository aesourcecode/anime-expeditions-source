--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    SettingsHandoff  -  moves a user's settings from a GitHub copy of the plugin to the Creator Store
    copy. Studio keeps a store-installed plugin's settings apart from local plugins' and neither can
    read the other's, so the two copies hand them over while both run in one Studio window, through
    CoreGui, which every plugin sees: the store copy asks, the GitHub copy answers, the store copy keeps
    what it lacked when it asked (its own first start writes defaults meanwhile). Each copy marks that
    it runs, every session: a GitHub copy that sees the store copy's mark steps aside, and a store copy
    that sees a GitHub copy's waits a moment for the answer before its first build.
      SettingsHandoff.KEYS     every setting the plugin keeps, with how a handed-over value merges;
                               server/tools/settings_keys.py fails a key the source uses and this lacks
      SettingsHandoff.FAMILIES prefixes of keys named after a panel or deck (PanelPersistence.settingKeys)
      SettingsHandoff.ask(plugin, hooks)      the store copy, once a session, before its first build: the
        mark, and a request until one was answered (setting HandoffDone). hooks.familyKeys() -> { key };
        hooks.importInventory(json) -> how many entries it added; hooks.arrived({ settings, items })
      SettingsHandoff.awaitAnswer(seconds)    the store copy: with a GitHub copy here, waits up to that
        long for its answer
      SettingsHandoff.answer(plugin, hooks)   a GitHub copy: its mark, answers a request with its
        settings, calls hooks.storeCopy() once when a store copy runs here. hooks.familyKeys() as above
      SettingsHandoff.storeCopyRuns()         a store copy's mark is in CoreGui now
      SettingsHandoff.stop()                  takes back what this copy put in CoreGui
]]

local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

local SettingsHandoff = {}

-- How a handed-over value meets the store copy's own: "missing" fills a setting it does
-- not have, "earliest" / "latest" / "most" keep the smaller or larger number, "inventory"
-- merges the local Inventory, "skip" never crosses.
SettingsHandoff.KEYS = {
    { "LocalInventory", "inventory" },
    { "ThemeJSON", "missing" },
    { "ThemeDefaults", "missing" },
    { "UIScale", "missing" },
    { "UIScaleBase", "missing" },
    { "PanelPositions", "missing" },
    { "PanelSizes", "missing" },
    { "PropsViewMode", "missing" },
    { "PropSectionCollapsed", "missing" },
    { "Shortcuts", "missing" },
    { "DisplayCmdAsMeta", "missing" },
    { "AutoEmitDelay", "missing" },
    { "AutoEmitMode", "missing" },
    { "ParticleCap", "missing" },
    { "PreviewMotion", "missing" },
    { "ShowHUD", "missing" },
    { "ShowInventory", "missing" },
    { "EdgeSnap", "missing" },
    { "Workspaces", "missing" },
    { "ConsoleOutput", "missing" },
    { "InventoryFavourites", "missing" },
    { "InventoryRecents", "missing" },
    { "InventoryOrder", "missing" },
    { "InventoryScale", "missing" },
    { "GraphEditorPresetsOpen", "missing" },
    { "GraphEditorScale", "missing" },
    { "GraphWindowSize", "missing" },
    { "ColorSequencePresets", "missing" },
    { "ColorPickerRecent", "missing" },
    { "ColorPickerSaved", "missing" },
    -- The licence: a trial and the days unregistered count from the first start of either
    -- copy.
    { "LocalTrialStart", "earliest" },
    { "_UnregisteredSince", "earliest" },
    { "_ReminderTurn", "most" },
    { "_LicenceSeen", "latest" },
    -- Each copy's own.
    { "LocalInventoryOwner", "skip" },
    { "LocalInventory_Pending", "skip" },
    { "PartIcles_PluginActive", "skip" },
    { "HandoffDone", "skip" }
}
SettingsHandoff.FAMILIES = { "Panel_", "Tab_", "Split_" }

local DONE_SETTING = "HandoffDone"
local REQUEST_NAME = "PartIclesSettingsHandoff"
local PRESENCE_NAME = "PartIclesStoreCopy"
local GITHUB_NAME = "PartIclesGitHubCopy"
-- A StringValue refuses 200,000 characters or more (Studio's error says so); a part stays
-- well under.
local CHUNK = 100000
-- The Inventory read again after a nil, as that may only be another window writing
-- (Plugin:GetSetting).
local READ_TRIES = 3
local READ_RETRY_SECONDS = 0.2

local _made = {}
local _connections = {}
-- The store copy's request while it waits, and whether an answer was kept.
local _request = nil
local _kept = false

local function own(instance)
    table.insert(_made, instance)
    return instance
end

local function listen(signal, handler)
    table.insert(_connections, signal:Connect(handler))
end

-- Every key this copy keeps: the list, and the ones named after its panels.
local function keysOf(hooks)
    local keys = {}
    for _, entry in ipairs(SettingsHandoff.KEYS) do
        if entry[2] ~= "skip" then
            keys[entry[1]] = entry[2]
        end
    end
    for _, key in ipairs(hooks.familyKeys and hooks.familyKeys() or {}) do
        keys[key] = keys[key] or "missing"
    end
    return keys
end

local function ruleOf(key)
    for _, entry in ipairs(SettingsHandoff.KEYS) do
        if entry[1] == key then
            return entry[2]
        end
    end
    for _, prefix in ipairs(SettingsHandoff.FAMILIES) do
        if string.sub(key, 1, #prefix) == prefix then
            return "missing"
        end
    end
    return nil
end

-- The store copy's own value and the handed-over one, merged by the key's rule; nil
-- leaves its own.
local function merged(rule, own, given)
    if own == nil then
        return given
    end
    if type(own) ~= "number" or type(given) ~= "number" then
        return nil
    end
    if rule == "earliest" and given < own then
        return given
    elseif (rule == "latest" or rule == "most") and given > own then
        return given
    end
    return nil
end

local function read(plugin, key)
    local ok, value = pcall(function()
        return plugin:GetSetting(key)
    end)
    return if ok then value else nil
end

local function readAgain(plugin, key)
    for attempt = 1, READ_TRIES do
        local value = read(plugin, key)
        if value ~= nil then
            return value
        end
        if attempt < READ_TRIES then
            task.wait(READ_RETRY_SECONDS)
        end
    end
    return nil
end

-- The GitHub copy: its settings, as JSON in StringValues under the request; "Answered"
-- last.
local function respond(plugin, hooks, request)
    if request:GetAttribute("Answered") then
        return
    end
    local settings = {}
    for key, rule in pairs(keysOf(hooks)) do
        local value = if rule == "inventory" then readAgain(plugin, key) else read(plugin, key)
        if value ~= nil then
            settings[key] = value
        end
    end
    local ok, json = pcall(function()
        return HttpService:JSONEncode({ settings = settings })
    end)
    if not ok then
        return
    end
    local parts = math.max(1, math.ceil(#json / CHUNK))
    for index = 1, parts do
        local part = Instance.new("StringValue")
        part.Name = "Part" .. index
        part.Value = string.sub(json, (index - 1) * CHUNK + 1, index * CHUNK)
        part.Parent = request
    end
    request:SetAttribute("Parts", parts)
    request:SetAttribute("Answered", true)
end

function SettingsHandoff.answer(plugin, hooks)
    local mark = own(Instance.new("Folder"))
    mark.Name = GITHUB_NAME
    mark.Parent = CoreGui
    local stepped = false
    local function seen(child)
        if child.Name == REQUEST_NAME and child:IsA("Folder") then
            respond(plugin, hooks, child)
        elseif child.Name == PRESENCE_NAME and not stepped then
            stepped = true
            if hooks.storeCopy then
                hooks.storeCopy()
            end
        end
    end
    listen(CoreGui.ChildAdded, seen)
    -- A waiting request is answered before the store copy's mark sets this copy aside.
    local children = CoreGui:GetChildren()
    table.sort(children, function(a, b)
        return a.Name == REQUEST_NAME and b.Name ~= REQUEST_NAME
    end)
    for _, child in ipairs(children) do
        seen(child)
    end
end

-- The store copy: what an answer holds, kept as the rules say against `mine`, its values
-- when it asked; the plain settings first, so the Inventory merge, which can wait, finds
-- them in. Returns how many settings it wrote and how many Inventory entries it added.
local function keep(plugin, hooks, request, mine)
    local pieces = {}
    for index = 1, request:GetAttribute("Parts") or 0 do
        local part = request:FindFirstChild("Part" .. index)
        if not part then
            return nil
        end
        table.insert(pieces, part.Value)
    end
    request:Destroy()
    local ok, data = pcall(function()
        return HttpService:JSONDecode(table.concat(pieces))
    end)
    if not ok or type(data) ~= "table" or type(data.settings) ~= "table" then
        return nil
    end
    local written, items = 0, 0
    local inventory = {}
    for key, given in pairs(data.settings) do
        local rule = ruleOf(key)
        if rule == "inventory" then
            table.insert(inventory, given)
        elseif rule and rule ~= "skip" then
            local own = if mine.asked[key] then mine.values[key] else read(plugin, key)
            local value = merged(rule, own, given)
            if value ~= nil then
                pcall(function()
                    plugin:SetSetting(key, value)
                end)
                written += 1
            end
        end
    end
    for _, given in ipairs(inventory) do
        if type(given) == "string" and hooks.importInventory then
            items += hooks.importInventory(given) or 0
        end
    end
    return { settings = written, items = items }
end

function SettingsHandoff.ask(plugin, hooks)
    local presence = own(Instance.new("Folder"))
    presence.Name = PRESENCE_NAME
    presence.Parent = CoreGui
    if read(plugin, DONE_SETTING) ~= nil then
        return
    end
    -- Its values now, before its own first start writes defaults: those do not count as
    -- its own.
    local mine = { values = {}, asked = {} }
    for key in pairs(keysOf(hooks)) do
        mine.values[key] = read(plugin, key)
        mine.asked[key] = true
    end
    local request = own(Instance.new("Folder"))
    request.Name = REQUEST_NAME
    _request = request
    _kept = false
    local function answered()
        if not request:GetAttribute("Answered") or request.Parent == nil then
            return
        end
        local summary = keep(plugin, hooks, request, mine)
        _request = nil
        if summary then
            pcall(function()
                plugin:SetSetting(DONE_SETTING, os.time())
            end)
            _kept = true
            if hooks.arrived then
                hooks.arrived(summary)
            end
        end
    end
    listen(request:GetAttributeChangedSignal("Answered"), answered)
    request.Parent = CoreGui
    answered()
end

function SettingsHandoff.awaitAnswer(seconds)
    if not _request or not CoreGui:FindFirstChild(GITHUB_NAME) then
        return
    end
    local started = os.clock()
    while _request ~= nil and not _kept and os.clock() - started < seconds do
        task.wait(0.1)
    end
end

function SettingsHandoff.storeCopyRuns()
    return CoreGui:FindFirstChild(PRESENCE_NAME) ~= nil
end

function SettingsHandoff.stop()
    for _, connection in ipairs(_connections) do
        connection:Disconnect()
    end
    table.clear(_connections)
    for _, instance in ipairs(_made) do
        instance:Destroy()
    end
    table.clear(_made)
    _request = nil
end

return SettingsHandoff
