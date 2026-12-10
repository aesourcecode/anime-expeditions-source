--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The local inventory's mesh frame sets: MeshParts named 1..N, serialized together, that fill a
    transformed Part's MeshFrames folder (Part/MeshFrames owns the folder's rules).
    Entry: { name, data, frameCount, _search, _type = "meshframes", isCustom = true }.
    LocalInventoryData saves the list under the JSON key "meshframes". No UI.
]]

local SerializationService = game:GetService("SerializationService")
local EncodingService = game:GetService("EncodingService")
local MeshFramesMod = require(script.Parent.Part.MeshFrames)

local LocalMeshFrames = {}

local _list = {}
local _hooks = {
    change = function(fn, ...)
        return fn(...)
    end,
    save = function() end,
    beginBatch = function() end,
    endBatch = function() end
}

-- LocalInventoryData binds { change, save, beginBatch, endBatch } once at load: every
-- change runs through `change`, which lays it on top of what another Studio window saved.
function LocalMeshFrames.bind(hooks)
    for key, fn in pairs(hooks) do
        _hooks[key] = fn
    end
end

-- Same tokenizer as LocalInventoryData._buildSearch / _search so every local list matches
-- alike.
local function buildSearch(parts)
    local lower = {}
    for _, part in ipairs(parts) do
        table.insert(lower, tostring(part):lower())
    end
    return table.concat(lower, " ")
end

local function matchesQuery(entry, query)
    for token in query:gmatch("%S+") do
        if not entry._search:find(token, 1, true) then
            return false
        end
    end
    return true
end

local function makeEntry(name, dataStr, frameCount)
    return {
        name = name,
        data = dataStr,
        frameCount = frameCount,
        _search = buildSearch({ name, tostring(frameCount) .. "f" }),
        _type = "meshframes",
        isCustom = true
    }
end

local function nameExists(name)
    for _, entry in ipairs(_list) do
        if entry.name == name then
            return true
        end
    end
    return false
end

-- Skips an entry with identical data; a clashing name gets a " (2)" style suffix.
local function add(name, dataStr, frameCount)
    if not name or name == "" or not dataStr or dataStr == "" then
        return false
    end
    frameCount = math.floor(tonumber(frameCount) or 0)
    if frameCount < 1 then
        return false
    end
    for _, entry in ipairs(_list) do
        if entry.data == dataStr then
            return false
        end
    end
    local finalName = name
    local suffix = 2
    while nameExists(finalName) do
        finalName = name .. " (" .. suffix .. ")"
        suffix += 1
    end
    table.insert(_list, makeEntry(finalName, dataStr, frameCount))
    _hooks.save()
    return true
end
function LocalMeshFrames.add(...)
    return _hooks.change(add, ...)
end

local function remove(name)
    for i, entry in ipairs(_list) do
        if entry.name == name then
            table.remove(_list, i)
            _hooks.save()
            return true
        end
    end
    return false
end
function LocalMeshFrames.remove(...)
    return _hooks.change(remove, ...)
end

local function rename(oldName, newName)
    if not newName or newName == "" then
        return false
    end
    for _, entry in ipairs(_list) do
        if entry.name == oldName then
            entry.name = newName
            entry._search = buildSearch({ newName, tostring(entry.frameCount) .. "f" })
            _hooks.save()
            return true
        end
    end
    return false
end
function LocalMeshFrames.rename(...)
    return _hooks.change(rename, ...)
end

function LocalMeshFrames.get()
    return _list
end

function LocalMeshFrames.count()
    return #_list
end

function LocalMeshFrames.search(query)
    if not query or query == "" then
        return _list
    end
    local trimmed = query:lower():match("^%s*(.-)%s*$")
    if trimmed == "" then
        return _list
    end
    local results = {}
    for _, entry in ipairs(_list) do
        if matchesQuery(entry, trimmed) then
            table.insert(results, entry)
        end
    end
    return results
end

function LocalMeshFrames.exportEntry(entry)
    return { name = entry.name, data = entry.data, frameCount = entry.frameCount }
end

function LocalMeshFrames.serializeForSave()
    local plain = {}
    for _, entry in ipairs(_list) do
        table.insert(plain, LocalMeshFrames.exportEntry(entry))
    end
    return plain
end

-- Replaces the list from a saved array (nil empties it). Never saves. An entry still
-- there keeps its table, as the open detail and the selection hold it; a table goes to
-- one entry only, as two can share a name.
function LocalMeshFrames.loadFromSave(savedList)
    local old = {}
    for _, entry in ipairs(_list) do
        old[entry.name] = entry
    end
    _list = {}
    if type(savedList) ~= "table" then
        return
    end
    for _, saved in ipairs(savedList) do
        local frameCount = math.floor(tonumber(saved.frameCount) or 0)
        if saved.name and saved.data and frameCount >= 1 then
            local fresh = makeEntry(tostring(saved.name), tostring(saved.data), frameCount)
            local entry = old[fresh.name]
            old[fresh.name] = nil
            if entry then
                for key, value in pairs(fresh) do
                    entry[key] = value
                end
            else
                entry = fresh
            end
            table.insert(_list, entry)
        end
    end
end

-- Merges through add and returns how many were added; the caller brackets it with
-- beginBatch / endBatch.
function LocalMeshFrames.importList(savedList)
    if type(savedList) ~= "table" then
        return 0
    end
    local count = 0
    for _, saved in ipairs(savedList) do
        if saved.name and saved.data and LocalMeshFrames.add(saved.name, saved.data, saved.frameCount) then
            count += 1
        end
    end
    return count
end

local function frameNumber(name)
    return tonumber(name:match("(%d+)%D*$"))
end

-- A frame's number: its own name, else the nearest Model ancestor's name (the Importer
-- wraps every frame in a Model named after the file and calls the mesh inside it
-- "default").
function LocalMeshFrames.frameNumberOf(part)
    local number = frameNumber(part.Name)
    local ancestor = part.Parent
    while number == nil and ancestor and ancestor:IsA("Model") do
        number = frameNumber(ancestor.Name)
        ancestor = ancestor.Parent
    end
    return number
end

-- Frame-number order (frame_001 < frame_002), numbered first, then the given order
-- (stable), so a set without numbers keeps its Explorer order. Returns true when no part
-- carried a number. InventoryMeshFramesDetail sorts deserialized frames the same way
-- before renaming them 1..N.
function LocalMeshFrames.sortByFrameNumber(parts)
    local numbers = {}
    local positions = {}
    local anyNumber = false
    for index, part in ipairs(parts) do
        numbers[part] = LocalMeshFrames.frameNumberOf(part)
        positions[part] = index
        if numbers[part] then
            anyNumber = true
        end
    end
    table.sort(parts, function(a, b)
        local numberA, numberB = numbers[a], numbers[b]
        if numberA and numberB and numberA ~= numberB then
            return numberA < numberB
        end
        if numberA and not numberB then
            return true
        end
        if numberB and not numberA then
            return false
        end
        return positions[a] < positions[b]
    end)
    return not anyNumber
end

-- "frame_001" -> "frame"; a name that is only digits falls back to a generic name.
local function baseName(name)
    local stripped = name:gsub("[%s_%-%.]*%d+$", "")
    if stripped == "" then
        return "MeshFrames"
    end
    return stripped
end

local isFrame = MeshFramesMod.isFrame

-- MeshParts (or Parts with a SpecialMesh), the frames in selected Models, and both among
-- a Folder's children; `accept(part)` may veto one. Returns frames, the first Folder's
-- name, how many selected instances gave nothing, and whether no frame had a number.
function LocalMeshFrames.collectFrames(selection, accept)
    local frames = {}
    local folderName = nil
    local skipped = 0
    local function take(part)
        if accept and not accept(part) then
            return false
        end
        table.insert(frames, part)
        return true
    end
    local function fromModel(model)
        local found = 0
        for _, descendant in ipairs(model:GetDescendants()) do
            if isFrame(descendant) and take(descendant) then
                found += 1
            end
        end
        return found
    end
    local function fromInstance(instance)
        if isFrame(instance) then
            return take(instance) and 1 or 0
        end
        if instance:IsA("Model") then
            return fromModel(instance)
        end
        return 0
    end
    for _, instance in ipairs(selection) do
        if instance:IsA("Folder") then
            local found = 0
            for _, child in ipairs(instance:GetChildren()) do
                found += fromInstance(child)
            end
            if found > 0 then
                folderName = folderName or instance.Name
            else
                skipped += 1
            end
        elseif fromInstance(instance) == 0 then
            skipped += 1
        end
    end
    local unnumbered = LocalMeshFrames.sortByFrameNumber(frames)
    return frames, folderName, skipped, unnumbered
end

-- Clones renamed 1..N are serialized together and destroyed afterwards. Non-archivable
-- frames cannot be cloned and are left out. Returns the data string and the frame count.
local function serializeClones(frames)
    local clones = {}
    for _, frame in ipairs(frames) do
        local clone = frame:Clone()
        if clone then
            clone.Name = tostring(#clones + 1)
            table.insert(clones, clone)
        end
    end
    if #clones == 0 then
        return nil, 0
    end
    local ok, dataStr = pcall(function()
        local raw = SerializationService:SerializeInstancesAsync(clones)
        local compressed = EncodingService:CompressBuffer(raw, Enum.CompressionAlgorithm.Zstd)
        return buffer.tostring(EncodingService:Base64Encode(compressed))
    end)
    for _, clone in ipairs(clones) do
        clone:Destroy()
    end
    if not ok then
        return nil, 0
    end
    return dataStr, #clones
end

-- Yields (SerializeInstancesAsync). Returns { imported, skipped, names } for the status
-- label.
function LocalMeshFrames.importFromSelection(selection)
    local frames, folderName, skipped, unnumbered = LocalMeshFrames.collectFrames(selection or {})
    if #frames == 0 then
        return { imported = 0, skipped = skipped, names = {} }
    end
    local note = unnumbered and " (no frame numbers found: Explorer order kept)" or nil
    local first = frames[1]
    local source = (first.Parent and first.Parent:IsA("Model")) and first.Parent or first
    local name = folderName or baseName(source.Name)
    _hooks.beginBatch()
    local dataStr, frameCount = serializeClones(frames)
    local added = dataStr ~= nil and LocalMeshFrames.add(name, dataStr, frameCount)
    _hooks.endBatch()
    if not added then
        return { imported = 0, skipped = skipped + 1, names = {} }
    end
    return { imported = 1, skipped = skipped, names = { name }, note = note }
end

return LocalMeshFrames
