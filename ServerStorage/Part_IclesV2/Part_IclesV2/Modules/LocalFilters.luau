--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The user's own filters of the local texture list: each a name and the ids of the textures put in
    it, listed in the Inventory's Filters menu after Favourites. No UI and no Roblox API.
    LocalInventoryData saves them under the JSON key "filters" as { { name, items = { "123", ... } }, ... }.
      LocalFilters.names() -> { name, ... }           in the order they were made
      LocalFilters.create(name) -> name | nil         trimmed; nil when empty, reserved or taken
      LocalFilters.rename(old, new) -> name | nil
      LocalFilters.remove(name) -> boolean            its textures stay in the inventory
      LocalFilters.add(name, ids) -> number           how many were not in it yet
      LocalFilters.take(name, ids) -> number          how many were taken out
      LocalFilters.has(name, id) / LocalFilters.count(name)
      LocalFilters.holdsAll(name, ids) -> boolean     false for no ids
        LocalFilters.passes(active, id) -> boolean      active: the names ticked in the menu; true when
                                                        none is a filter here, or the id is in one
      LocalFilters.forget(id)                         a texture left the inventory; the caller saves
      LocalFilters.serializeForSave() / loadFromSave(list)
      LocalFilters.exportFor(ids) -> list             only the filters and items among those ids
      LocalFilters.importList(list, known) -> number  merges by name; known(id) says the texture exists
]]

local LocalFilters = {}

LocalFilters.MAX_NAME = 24

-- Options the Filters menu already has under these names.
local RESERVED = { all = true, favourites = true }

-- { { name = string, items = { [id] = true }, size = number }, ... }
local _filters = {}
local _hooks = {
    change = function(fn, ...)
        return fn(...)
    end,
    save = function() end
}

-- LocalInventoryData binds { change, save }: every change runs through `change`, which
-- lays it on top of what another Studio window saved.
function LocalFilters.bind(hooks)
    for key, hook in pairs(hooks) do
        _hooks[key] = hook
    end
end

local function clean(name)
    if type(name) ~= "string" then
        return nil
    end
    local trimmed = string.match(name, "^%s*(.-)%s*$")
    if trimmed == "" then
        return nil
    end
    return string.sub(trimmed, 1, LocalFilters.MAX_NAME)
end

local function find(name)
    local wanted = string.lower(name)
    for index, filter in ipairs(_filters) do
        if string.lower(filter.name) == wanted then
            return filter, index
        end
    end
    return nil, nil
end

function LocalFilters.names()
    local names = table.create(#_filters)
    for index, filter in ipairs(_filters) do
        names[index] = filter.name
    end
    return names
end

local function make(name)
    local cleaned = clean(name)
    if not cleaned or RESERVED[string.lower(cleaned)] or find(cleaned) then
        return nil
    end
    local filter = { name = cleaned, items = {}, size = 0 }
    table.insert(_filters, filter)
    return filter
end

local function create(name)
    local filter = make(name)
    if not filter then
        return nil
    end
    _hooks.save()
    return filter.name
end
function LocalFilters.create(...)
    return _hooks.change(create, ...)
end

local function rename(oldName, newName)
    local filter = find(oldName)
    local cleaned = clean(newName)
    if not filter or not cleaned or RESERVED[string.lower(cleaned)] then
        return nil
    end
    local taken = find(cleaned)
    if taken and taken ~= filter then
        return nil
    end
    filter.name = cleaned
    _hooks.save()
    return cleaned
end
function LocalFilters.rename(...)
    return _hooks.change(rename, ...)
end

local function remove(name)
    local _, index = find(name)
    if not index then
        return false
    end
    table.remove(_filters, index)
    _hooks.save()
    return true
end
function LocalFilters.remove(...)
    return _hooks.change(remove, ...)
end

local function put(filter, id)
    local key = tostring(id)
    if filter.items[key] then
        return false
    end
    filter.items[key] = true
    filter.size += 1
    return true
end

local function add(name, ids)
    local filter = find(name)
    if not filter then
        return 0
    end
    local added = 0
    for _, id in ipairs(ids) do
        if put(filter, id) then
            added += 1
        end
    end
    if added > 0 then
        _hooks.save()
    end
    return added
end
function LocalFilters.add(...)
    return _hooks.change(add, ...)
end

local function take(name, ids)
    local filter = find(name)
    if not filter then
        return 0
    end
    local taken = 0
    for _, id in ipairs(ids) do
        local key = tostring(id)
        if filter.items[key] then
            filter.items[key] = nil
            filter.size -= 1
            taken += 1
        end
    end
    if taken > 0 then
        _hooks.save()
    end
    return taken
end
function LocalFilters.take(...)
    return _hooks.change(take, ...)
end

function LocalFilters.has(name, id)
    local filter = find(name)
    return filter ~= nil and filter.items[tostring(id)] == true
end

function LocalFilters.count(name)
    local filter = find(name)
    return filter and filter.size or 0
end

function LocalFilters.holdsAll(name, ids)
    local filter = find(name)
    if not filter or #ids == 0 then
        return false
    end
    for _, id in ipairs(ids) do
        if not filter.items[tostring(id)] then
            return false
        end
    end
    return true
end

function LocalFilters.passes(active, id)
    local key = tostring(id)
    local narrowed = false
    for _, filter in ipairs(_filters) do
        if active[filter.name] then
            if filter.items[key] then
                return true
            end
            narrowed = true
        end
    end
    return not narrowed
end

function LocalFilters.forget(id)
    local key = tostring(id)
    for _, filter in ipairs(_filters) do
        if filter.items[key] then
            filter.items[key] = nil
            filter.size -= 1
        end
    end
end

-- Items in a steady order, so an unchanged inventory saves to the same text.
local function serialize(filter, wanted)
    local items = {}
    for key in pairs(filter.items) do
        if wanted == nil or wanted[key] then
            table.insert(items, key)
        end
    end
    table.sort(items)
    return { name = filter.name, items = items }
end

function LocalFilters.serializeForSave()
    local list = table.create(#_filters)
    for index, filter in ipairs(_filters) do
        list[index] = serialize(filter, nil)
    end
    return list
end

function LocalFilters.exportFor(ids)
    local wanted = {}
    for _, id in ipairs(ids) do
        wanted[tostring(id)] = true
    end
    local list = {}
    for _, filter in ipairs(_filters) do
        local saved = serialize(filter, wanted)
        if #saved.items > 0 then
            table.insert(list, saved)
        end
    end
    return list
end

-- Adds what `list` holds to the filters here; makes no save of its own.
local function merge(list, known)
    local added = 0
    if type(list) ~= "table" then
        return added
    end
    for _, saved in ipairs(list) do
        if type(saved) == "table" and type(saved.items) == "table" then
            local cleaned = clean(saved.name)
            local filter = cleaned and (find(cleaned) or make(cleaned))
            if filter then
                for _, id in ipairs(saved.items) do
                    if (known == nil or known(tostring(id))) and put(filter, id) then
                        added += 1
                    end
                end
            end
        end
    end
    return added
end

function LocalFilters.loadFromSave(list)
    _filters = {}
    merge(list, nil)
end

local function importList(list, known)
    local added = merge(list, known)
    _hooks.save()
    return added
end
function LocalFilters.importList(...)
    return _hooks.change(importList, ...)
end

return LocalFilters
