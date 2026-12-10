--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The user's local textures, flipbooks, serialized assets and mesh frame sets, saved as JSON in a
    plugin setting with a ServerStorage backup. LocalMeshFrames owns the mesh frame list (key
    "meshframes") and LocalFilters the texture filters (key "filters"); both are saved here. No UI.
]]

local Log = require(script.Parent.Part.Log)
local LocalMeshFrames = require(script.Parent.LocalMeshFrames)
local LocalFilters = require(script.Parent.LocalFilters)

local HttpService = game:GetService("HttpService")
local SS = game:GetService("SerializationService")
local ES = game:GetService("EncodingService")

local LocalInventoryData = {}

local _plugin = nil
local _textures = {} -- { {id, name, grid?, gridRows?}, ... }
local _flipbooks = {} -- { {name, textures={...}}, ... }
local _assets = {} -- { {name, data, className, _type="asset"}, ... }

-- What is kept of a texture's grid: `grid`, its sheet's columns, and `gridRows` when the
-- sheet is not square. Nothing for what is not a sheet of two frames or more.
local function sheetShape(grid, rows)
    if typeof(grid) ~= "number" then
        return nil, nil
    end
    local columns = math.floor(grid)
    local down = columns
    if typeof(rows) == "number" then
        down = math.floor(rows)
    end
    if columns < 1 or down < 1 or columns * down < 2 then
        return nil, nil
    end
    if down == columns then
        return columns, nil
    end
    return columns, down
end

local BACKUP_NAME = "_PartIclesInventoryBackup"
local SETTING = "LocalInventory"
-- Names this settings store, so a place's backup it wrote is known as its own (_choose).
local OWNER_SETTING = "LocalInventoryOwner"
-- Older plugins set this around a save; the stored text decides which copy is newest
-- instead.
local OLD_PENDING = "LocalInventory_Pending"
-- Another window writing can make a read come back nil for a moment (Plugin:GetSetting).
local READ_TRIES = 3
local READ_RETRY_SECONDS = 0.2
local RECHECK_SECONDS = 2
local WRITE_RETRY_SECONDS = 0.5
-- How often a save beaten by another window's is laid again on top of it.
local RELAY_TRIES = 2

-- Every Studio window runs its own copy of the plugin, each holding the whole list, and
-- they share the stored copy ("multiple instances of the same plugin can run
-- simultaneously", Plugin:GetSetting). A change first takes a copy another window stored
-- since (its text is not the one this window last read or wrote, and it is not older),
-- then saves on top of it with the next revision, at least the time in seconds, so
-- windows that never read each other's copies still compare. The changes made inside a
-- batch, and the one behind a save, are kept as calls, so they can be laid again on a
-- copy another window stored meanwhile.
local _seenJson = nil -- the stored text this window last read or wrote
local _seenRevision = -1 -- its revision; -1: none
local _storedSeen = false -- the stored copy itself was read or written, not only a backup
local _owner = nil -- this settings store's name (OWNER_SETTING)
local _batches = {} -- [thread] = how many batches it has open
local _batchOps = {} -- the changes made inside the open batches: { fn, args }
local _threadOps = {} -- [thread] = the change it runs now; the changes that one calls are part of it
local _replaying = false -- laying changes again: one save after them all

local function _saveBackup(json)
    -- A backup ModuleScript in ServerStorage, so the data survives the plugin being
    -- replaced.
    local ss = game:GetService("ServerStorage")
    local existing = ss:FindFirstChild(BACKUP_NAME)
    if not existing then
        existing = Instance.new("ModuleScript")
        existing.Name = BACKUP_NAME
        existing.Parent = ss
    end
    existing.Source = "return " .. string.format("%q", json)
end

-- Decodes the `return "<json>"` text _saveBackup writes, reversing string.format("%q").
-- Returns nil for any other shape, so the backup is read as data and never executed.
local BACKUP_PREFIX = 'return "'
local function _decodeBackupSource(source)
    if #source <= #BACKUP_PREFIX then
        return nil
    end
    if string.sub(source, 1, #BACKUP_PREFIX) ~= BACKUP_PREFIX or string.sub(source, -1) ~= '"' then
        return nil
    end
    local body = string.sub(source, #BACKUP_PREFIX + 1, -2)
    local pieces = {}
    local index = 1
    while index <= #body do
        local special = string.find(body, '[\\"]', index)
        if not special then
            table.insert(pieces, string.sub(body, index))
            break
        end
        -- A bare quote would end the literal early; anything after it would be code.
        if string.sub(body, special, special) == '"' then
            return nil
        end
        table.insert(pieces, string.sub(body, index, special - 1))
        local escaped = string.sub(body, special + 1, special + 1)
        if escaped == "\\" or escaped == '"' or escaped == "\n" then
            table.insert(pieces, escaped)
            index = special + 2
        elseif escaped == "r" then
            table.insert(pieces, "\r")
            index = special + 2
        elseif string.sub(body, special + 1, special + 3) == "000" then
            table.insert(pieces, "\0")
            index = special + 4
        else
            return nil
        end
    end
    return table.concat(pieces)
end

local function _loadBackup()
    local ss = game:GetService("ServerStorage")
    local mod = ss:FindFirstChild(BACKUP_NAME)
    if not mod or not mod:IsA("ModuleScript") then
        return nil
    end
    local ok, source = pcall(function()
        return mod.Source
    end)
    if not ok or type(source) ~= "string" then
        return nil
    end
    return _decodeBackupSource(source)
end

-- What a save and an export hold.
local function _snapshot()
    local data = { textures = {}, flipbooks = {}, assets = {}, meshframes = LocalMeshFrames.serializeForSave() }
    data.filters = LocalFilters.serializeForSave()
    for _, t in ipairs(_textures) do
        local te = { id = t.id, name = t.name }
        if t.grid then
            te.grid = t.grid
            te.gridRows = t.gridRows
        end
        table.insert(data.textures, te)
    end
    for _, f in ipairs(_flipbooks) do
        table.insert(data.flipbooks, { name = f.name, textures = f.textures })
    end
    for _, a in ipairs(_assets) do
        local ae = { name = a.name, data = a.data, className = a.className }
        if a.itemCount then
            ae.itemCount = a.itemCount
        end
        if a.parentPath then
            ae.parentPath = a.parentPath
        end
        if a.paths then
            ae.paths = a.paths
        end
        table.insert(data.assets, ae)
    end
    return data
end

local function _revisionOf(data)
    return tonumber(data.revision) or 0
end

local function _decode(json)
    if type(json) ~= "string" then
        return nil
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(json)
    end)
    if ok and typeof(data) == "table" then
        return data
    end
    return nil
end

-- A setting's value; a nil is asked again, as it may only be another window writing.
local function _readSetting(key, tries)
    for attempt = 1, tries do
        local ok, value = pcall(function()
            return _plugin:GetSetting(key)
        end)
        if ok and value ~= nil then
            return value
        end
        if attempt < tries then
            task.wait(READ_RETRY_SECONDS)
        end
    end
    return nil
end

local function _readStored(tries)
    local value = _readSetting(SETTING, tries)
    return if type(value) == "string" then value else nil
end

local function _storedIs(json)
    local ok, value = pcall(function()
        return _plugin:GetSetting(SETTING)
    end)
    return ok and value == json
end

-- This settings store's name, made the first time a start finds none.
local function _ownerName()
    local value = _readSetting(OWNER_SETTING, 1) or _readSetting(OWNER_SETTING, READ_TRIES)
    if type(value) ~= "string" then
        value = HttpService:GenerateGUID(false)
        pcall(function()
            _plugin:SetSetting(OWNER_SETTING, value)
        end)
    end
    return value
end

-- A copy other than this window's last one replaces the lists when an older plugin stored
-- it (no revision) or another window did at this revision or later. Lower: a copy this
-- window's last write should have replaced.
local function _isNewer(data)
    return data.revision == nil or _revisionOf(data) >= _seenRevision
end

-- The copy to start from. This place's backup wins over the stored copy only when this
-- store wrote it (a place is shared in Team Create, a store install keeps its own
-- settings) and it is newer (a write that did not take); a stored copy without a revision
-- is an older plugin's later save. Otherwise a backup counts only when nothing is stored.
local function _choose(stored, backup)
    if
        stored
        and backup
        and stored.revision ~= nil
        and _owner ~= nil
        and backup.owner == _owner
        and _revisionOf(backup) > _revisionOf(stored)
    then
        return backup
    end
    return stored or backup
end

local _buildSearch

-- Replaces the lists with a saved copy's. An entry still there keeps its table, as the
-- open detail and the selection hold it; a table goes to one entry only, as two can share
-- a name. A copy an older plugin stored (no revision) leaves this window's count as it
-- was.
local function _loadData(data)
    local oldTextures, oldFlipbooks, oldAssets = {}, {}, {}
    for _, t in ipairs(_textures) do
        oldTextures[t.id] = t
    end
    for _, f in ipairs(_flipbooks) do
        oldFlipbooks[f.name] = f
    end
    for _, a in ipairs(_assets) do
        oldAssets[a.name] = a
    end
    _textures = {}
    _flipbooks = {}
    _assets = {}
    if data.textures then
        for _, t in ipairs(data.textures) do
            if t.id then
                local id = tostring(t.id)
                local entry = oldTextures[id] or { isCustom = true }
                oldTextures[id] = nil
                entry.id = id
                entry.name = t.name or id
                entry._search = _buildSearch({ t.name or "", t.id })
                entry.grid, entry.gridRows = sheetShape(t.grid, t.gridRows)
                table.insert(_textures, entry)
            end
        end
    end
    if data.flipbooks then
        for _, f in ipairs(data.flipbooks) do
            if f.name and f.textures and #f.textures > 0 then
                local entry = oldFlipbooks[f.name] or { _type = "meshflipbook" }
                oldFlipbooks[f.name] = nil
                entry.name = f.name
                entry.textures = f.textures
                entry._search = _buildSearch({ f.name, tostring(#f.textures) .. "f" })
                table.insert(_flipbooks, entry)
            end
        end
    end
    if data.assets then
        for _, a in ipairs(data.assets) do
            if a.name and a.data then
                local entry = oldAssets[a.name] or { _type = "asset", isCustom = true }
                oldAssets[a.name] = nil
                entry.name = a.name
                entry.data = a.data
                entry.className = a.className or "Instance"
                entry._search = _buildSearch({ a.name, a.className or "" })
                entry.itemCount = a.itemCount
                entry.parentPath = a.parentPath
                entry.paths = a.paths
                table.insert(_assets, entry)
            end
        end
    end
    LocalMeshFrames.loadFromSave(data.meshframes)
    LocalFilters.loadFromSave(data.filters)
    _seenRevision = if data.revision ~= nil then _revisionOf(data) else math.max(_seenRevision, 0)
end

-- Loads the stored text when another window stored it since; the first stored copy seen
-- is chosen against this place's backup, as at start. Returns whether it loaded.
local function _takeStored(json)
    if json == nil or json == _seenJson then
        return false
    end
    local data = _decode(json)
    if not data then
        return false
    end
    local take
    if _storedSeen then
        take = _isNewer(data)
    else
        take = _choose(data, _decode(_loadBackup())) == data
    end
    if take then
        _loadData(data)
    end
    _seenJson = json
    _storedSeen = true
    return take
end

-- Lays changes made on an older copy again on the lists, with one save after them (the
-- caller's).
local function _replay(ops)
    local thread = coroutine.running()
    local outer = _threadOps[thread]
    _replaying = true
    _threadOps[thread] = ops
    for _, op in ipairs(ops) do
        pcall(op.fn, table.unpack(op.args, 1, op.args.n))
    end
    _threadOps[thread] = outer
    _replaying = false
end

local _finishBatch

-- Drops the batches of threads cancelled inside one (a closed panel, a teardown); whether
-- one is open.
local function _pruneBatches()
    local open = false
    for thread in pairs(_batches) do
        if coroutine.status(thread) == "dead" then
            _batches[thread] = nil
        else
            open = true
        end
    end
    return open
end

-- Whether a batch is open; the last one's thread dead, it ends here as endBatch would
-- have ended it.
local function _batchOpen()
    local had = next(_batches) ~= nil
    local open = _pruneBatches()
    if had and not open then
        _finishBatch()
    end
    return open
end

-- Before a change: a copy another window stored since replaces the lists.
local function _syncFromStored()
    if not _plugin or _batchOpen() then
        return
    end
    local json = _readStored(READ_TRIES)
    -- A batch that began while the read waited is laid on the newest copy when it ends.
    if _batchOpen() then
        return
    end
    _takeStored(json)
end

-- `ops`: the calls that made this change, laid again on a copy another window stores at
-- the same moment. Several windows: see above.
local function _save(ops, relays)
    if not _plugin or _replaying or _batchOpen() then
        return
    end
    ops = ops or _threadOps[coroutine.running()] or {}
    relays = relays or 0
    local data = _snapshot()
    local revision = math.max(_seenRevision + 1, os.time())
    data.revision = revision
    data.owner = _owner
    local ok, json = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not ok then
        Log.warn("[Part-Icles] Failed to encode inventory data")
        return
    end
    -- The setting's size cap is not published (about 1 MB): warn near it.
    if #json > 950000 then
        Log.warn(
            string.format(
                "[Part-Icles] Inventory near plugin storage limit (%d / ~1MB). Consider exporting + clearing some entries.",
                #json
            )
        )
    end
    local setOk, setErr = pcall(function()
        _plugin:SetSetting(SETTING, json)
    end)
    if not setOk then
        Log.warn("[Part-Icles] Failed to save inventory: " .. tostring(setErr))
    end
    -- The backup write can fail (a read-only place, quotas): warned, as recovery then
    -- rests on the setting alone.
    local backupOk, backupErr = pcall(_saveBackup, json)
    if not backupOk then
        Log.warn("[Part-Icles] Failed to save inventory backup: " .. tostring(backupErr))
    end
    _seenRevision = revision
    _seenJson = json
    _storedSeen = true
    -- A write can fail without an error while another window writes, or past the size cap
    -- (Plugin:SetSetting); another window may store over it at once. Read back: a copy
    -- another window stored at this revision or later gets this change laid again on it;
    -- nothing readable or an older copy gets this one written once more. Neither working,
    -- a warning.
    if _storedIs(json) then
        return
    end
    local plugin = _plugin
    task.delay(WRITE_RETRY_SECONDS, function()
        if _plugin ~= plugin or _batchOpen() or _seenJson ~= json then
            return
        end
        local current = _readStored(READ_TRIES)
        if _seenJson ~= json or current == json then
            return
        end
        local data = _decode(current)
        if data and _isNewer(data) then
            if relays < RELAY_TRIES then
                _takeStored(current)
                _replay(ops)
                _save(ops, relays + 1)
            else
                Log.warn(
                    "[Part-Icles] An Inventory change could not be saved: another Studio window kept saving at the same moment. Make the change again."
                )
            end
            return
        end
        pcall(function()
            _plugin:SetSetting(SETTING, json)
        end)
        if not _storedIs(json) then
            Log.warn(
                "[Part-Icles] The Inventory could not be saved to the plugin's settings (another Studio window was writing, or it is too big). This place's ServerStorage keeps a backup: save the place, or Export the Inventory."
            )
        end
    end)
end

-- A batch ended: a copy another window stored meanwhile gets the batch's changes laid on
-- it.
function _finishBatch()
    if not _plugin then
        _batchOps = {}
        return
    end
    local json = _readStored(READ_TRIES)
    -- A batch that began while the read waited ends these changes with its own.
    if _pruneBatches() then
        return
    end
    local ops = _batchOps
    _batchOps = {}
    if _takeStored(json) then
        _replay(ops)
    end
    _save(ops)
end

-- One change to the lists (`fn` saves when it changed something), on top of any copy
-- another window stored; inside a batch it is kept with the batch's changes. The changes
-- `fn` calls are part of it.
local function _change(fn, ...)
    local thread = coroutine.running()
    if _threadOps[thread] then
        return fn(...)
    end
    local op = { fn = fn, args = table.pack(...) }
    if not _batchOpen() then
        _syncFromStored()
    end
    -- A batch open now, perhaps since the read above waited, lays this change again when
    -- it ends.
    if _batchOpen() then
        table.insert(_batchOps, op)
    end
    _threadOps[thread] = { op }
    local results = table.pack(pcall(fn, ...))
    _threadOps[thread] = nil
    if not results[1] then
        error(results[2], 0)
    end
    return table.unpack(results, 2, results.n)
end

local function _changing(fn)
    return function(...)
        return _change(fn, ...)
    end
end

-- Brackets a bulk import: changes inside save once, when the last open batch ends.
function LocalInventoryData.beginBatch()
    if not _batchOpen() then
        _syncFromStored()
    end
    local thread = coroutine.running()
    _batches[thread] = (_batches[thread] or 0) + 1
end
function LocalInventoryData.endBatch()
    local thread = coroutine.running()
    local count = _batches[thread]
    if not count then
        return
    end
    _batches[thread] = if count > 1 then count - 1 else nil
    if not _batchOpen() then
        _finishBatch()
    end
end

LocalMeshFrames.bind({
    change = _change,
    save = _save,
    beginBatch = LocalInventoryData.beginBatch,
    endBatch = LocalInventoryData.endBatch
})
LocalFilters.bind({ change = _change, save = _save })

function _buildSearch(parts)
    local lower = {}
    for _, p in ipairs(parts) do
        table.insert(lower, tostring(p):lower())
    end
    return table.concat(lower, " ")
end

function LocalInventoryData.init(pluginRef)
    -- A batch a teardown cancelled (a theme change during an upload) is saved before the
    -- lists reload.
    if _plugin and (next(_batches) ~= nil or #_batchOps > 0) then
        _batches = {}
        _finishBatch()
    end
    _plugin = pluginRef
    -- Emptied so a plugin re-toggle does not duplicate entries.
    _textures = {}
    _flipbooks = {}
    _assets = {}
    LocalMeshFrames.loadFromSave(nil)
    LocalFilters.loadFromSave(nil)
    _seenJson = nil
    _seenRevision = -1
    _storedSeen = false
    _batches = {}
    _batchOps = {}
    _threadOps = {}
    _replaying = false
    _owner = _ownerName()
    if _plugin:GetSetting(OLD_PENDING) ~= nil then
        pcall(function()
            _plugin:SetSetting(OLD_PENDING, nil)
        end)
    end
    local storedJson = _readStored(1)
    local stored = _decode(storedJson)
    local backup = _decode(_loadBackup())
    local chosen = _choose(stored, backup)
    if chosen then
        _loadData(chosen)
    end
    if chosen and chosen == backup then
        Log.print("[Part-Icles] Restored inventory from this place's backup")
    end
    if stored then
        _seenJson = storedJson
        _storedSeen = true
    else
        -- Nothing read: another window may have been writing at that moment.
        local plugin = _plugin
        task.delay(RECHECK_SECONDS, function()
            if _plugin == plugin and not _storedSeen then
                _syncFromStored()
            end
        end)
    end
end

local function _search(list, query)
    if not query or query == "" then
        return list
    end
    local q = query:lower():match("^%s*(.+)%s*$")
    if q == "" then
        return list
    end
    local results = {}
    for _, item in ipairs(list) do
        local miss = false
        for token in q:gmatch("%S+") do
            if not item._search:find(token, 1, true) then
                miss = true
                break
            end
        end
        if not miss then
            results[#results + 1] = item
        end
    end
    return results
end

LocalInventoryData.addTexture = _changing(function(id, name)
    id = tostring(id):match("%d+")
    if not id or id == "" then
        return false
    end
    for _, t in ipairs(_textures) do
        if t.id == id then
            return false
        end
    end
    table.insert(_textures, { id = id, name = name or id, _search = _buildSearch({ name or "", id }), isCustom = true })
    _save()
    return true
end)
LocalInventoryData.removeTexture = _changing(function(id)
    id = tostring(id)
    for i, t in ipairs(_textures) do
        if t.id == id then
            table.remove(_textures, i)
            LocalFilters.forget(id)
            _save()
            return true
        end
    end
    return false
end)
LocalInventoryData.renameTexture = _changing(function(id, newName)
    if not newName or newName == "" then
        return false
    end
    for _, t in ipairs(_textures) do
        if t.id == tostring(id) then
            t.name = newName
            t._search = _buildSearch({ newName, t.id })
            _save()
            return true
        end
    end
    return false
end)
-- `grid` is the sheet's columns. `rows` left out: a square sheet. nil for both: no grid.
LocalInventoryData.setTextureGrid = _changing(function(id, grid, rows)
    for _, t in ipairs(_textures) do
        if t.id == tostring(id) then
            t.grid, t.gridRows = sheetShape(grid, rows)
            _save()
            return true
        end
    end
    return false
end)
function LocalInventoryData.getTextures()
    return _textures
end
function LocalInventoryData.searchTextures(query)
    return _search(_textures, query)
end
function LocalInventoryData.getTextureCount()
    return #_textures
end

local function _texturesMatch(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if a[i] ~= b[i] then
            return false
        end
    end
    return true
end

LocalInventoryData.addFlipbook = _changing(function(name, textureIds)
    if not name or name == "" or not textureIds or #textureIds == 0 then
        return false
    end
    -- The same name and textures: skip.
    for _, f in ipairs(_flipbooks) do
        if f.name == name and _texturesMatch(f.textures, textureIds) then
            return false
        end
    end
    -- A taken name gets a suffix instead of being replaced.
    local baseName, finalName = name, name
    local suffix = 2
    local function nameExists(n)
        for _, f in ipairs(_flipbooks) do
            if f.name == n then
                return true
            end
        end
        return false
    end
    while nameExists(finalName) do
        finalName = baseName .. " (" .. suffix .. ")"
        suffix = suffix + 1
    end
    name = finalName
    table.insert(_flipbooks, {
        name = name,
        textures = textureIds,
        _search = _buildSearch({ name, tostring(#textureIds) .. "f" }),
        _type = "meshflipbook"
    })
    _save()
    return true
end)

LocalInventoryData.removeFlipbook = _changing(function(name)
    for i, f in ipairs(_flipbooks) do
        if f.name == name then
            table.remove(_flipbooks, i)
            _save()
            return true
        end
    end
    return false
end)

LocalInventoryData.renameFlipbook = _changing(function(oldName, newName)
    if not newName or newName == "" then
        return false
    end
    for _, f in ipairs(_flipbooks) do
        if f.name == oldName then
            f.name = newName
            f._search = _buildSearch({ newName, tostring(#f.textures) .. "f" })
            _save()
            return true
        end
    end
    return false
end)

function LocalInventoryData.getFlipbooks()
    return _flipbooks
end

function LocalInventoryData.searchFlipbooks(query)
    return _search(_flipbooks, query)
end
function LocalInventoryData.getFlipbookCount()
    return #_flipbooks
end

function LocalInventoryData.serializeInstance(instance)
    local raw = SS:SerializeInstancesAsync({ instance })
    local compressed = ES:CompressBuffer(raw, Enum.CompressionAlgorithm.Zstd)
    return buffer.tostring(ES:Base64Encode(compressed)), instance.ClassName
end

-- Imported Events fail closed: every event's Configuration gets ImportedUntrusted=true
-- and Enabled=false. Only Trust (EventsSchema.trustEvent / trustAllEvents) lets the
-- Module run; turning Enabled on does not.
local EventsSchema = require(script.Parent.Part.EventsSchema)

local function stampImportedTree(instances)
    for _, root in ipairs(instances) do
        EventsSchema.stampImportedUntrusted(root)
        for _, desc in ipairs(root:GetDescendants()) do
            EventsSchema.stampImportedUntrusted(desc)
        end
    end
end

function LocalInventoryData.deserializeAsset(dataStr)
    local b64 = buffer.fromstring(dataStr)
    local compressed = ES:Base64Decode(b64)
    local raw = ES:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
    local instances = SS:DeserializeInstancesAsync(raw)
    stampImportedTree(instances)
    return instances
end

-- Large exports: Zstd, then Base64 with a "PICZ:" prefix.
local MAX_TEXTBOX = 199000
function LocalInventoryData.compressExport(json)
    local raw = buffer.fromstring(json)
    local compressed = ES:CompressBuffer(raw, Enum.CompressionAlgorithm.Zstd)
    return "PICZ:" .. buffer.tostring(ES:Base64Encode(compressed))
end
function LocalInventoryData.decompressImport(text)
    if not text or text == "" then
        return text
    end
    if text:sub(1, 5) == "PICZ:" then
        local b64 = buffer.fromstring(text:sub(6))
        local compressed = ES:Base64Decode(b64)
        local raw = ES:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
        return buffer.tostring(raw)
    end
    return text
end
function LocalInventoryData.getMaxTextbox()
    return MAX_TEXTBOX
end

-- The parent's DataModel path, so an import can put the item back in its folders.
local function _getParentPath(instance)
    local parts = {}
    local current = instance.Parent
    while current and current ~= game do
        table.insert(parts, 1, current.Name)
        current = current.Parent
    end
    return #parts > 0 and table.concat(parts, ".") or nil
end

local function _assetNameExists(n)
    for _, a in ipairs(_assets) do
        if a.name == n then
            return true
        end
    end
    return false
end

LocalInventoryData.addAsset = _changing(function(name, base64Data, className, parentPath, paths, itemCount)
    if not name or name == "" or not base64Data or base64Data == "" then
        return false
    end
    -- Identical data: skip.
    for _, a in ipairs(_assets) do
        if a.data == base64Data then
            return false
        end
    end
    local baseName, finalName = name, name
    local suffix = 2
    while _assetNameExists(finalName) do
        finalName = baseName .. " (" .. suffix .. ")"
        suffix = suffix + 1
    end
    local entry = {
        name = finalName,
        data = base64Data,
        className = className or "Instance",
        _search = _buildSearch({ finalName, className or "" }),
        _type = "asset",
        isCustom = true
    }
    if parentPath then
        entry.parentPath = parentPath
    end
    if paths then
        entry.paths = paths
    end
    if itemCount then
        entry.itemCount = itemCount
    end
    table.insert(_assets, entry)
    _save()
    return true
end)

LocalInventoryData.removeAsset = _changing(function(name)
    for i, a in ipairs(_assets) do
        if a.name == name then
            table.remove(_assets, i)
            _save()
            return true
        end
    end
    return false
end)

LocalInventoryData.renameAsset = _changing(function(oldName, newName)
    if not newName or newName == "" then
        return false
    end
    for _, a in ipairs(_assets) do
        if a.name == oldName then
            a.name = newName
            a._search = _buildSearch({ newName, a.className or "" })
            _save()
            return true
        end
    end
    return false
end)

function LocalInventoryData.getAssets()
    return _assets
end
function LocalInventoryData.searchAssets(query)
    return _search(_assets, query)
end
function LocalInventoryData.getAssetCount()
    return #_assets
end

function LocalInventoryData.importAssetFromSelection(selectionArray, storeDirs)
    local imported, skipped = 0, 0
    LocalInventoryData.beginBatch()
    for _, instance in ipairs(selectionArray) do
        local ok, dataStr, className = pcall(function()
            local d, c = LocalInventoryData.serializeInstance(instance)
            return d, c
        end)
        if ok and dataStr then
            local parentPath = storeDirs and _getParentPath(instance) or nil
            if LocalInventoryData.addAsset(instance.Name, dataStr, className, parentPath) then
                imported = imported + 1
            else
                skipped = skipped + 1
            end
        else
            skipped = skipped + 1
        end
    end
    LocalInventoryData.endBatch()
    return { imported = imported, skipped = skipped }
end

-- Each selected Folder of Decals / Textures becomes a flipbook, frames in numeric name
-- order.

function LocalInventoryData.importFromSelection(selectionArray)
    local imported, skipped = 0, 0
    local names = {}
    LocalInventoryData.beginBatch()
    for _, instance in ipairs(selectionArray) do
        if not instance:IsA("Folder") then
            skipped = skipped + 1
            continue
        end
        local decals = {}
        for _, child in pairs(instance:GetChildren()) do
            pcall(function()
                if child.Texture and child.Texture ~= "" then
                    table.insert(decals, { name = child.Name, texture = child.Texture })
                end
            end)
        end
        if #decals == 0 then
            skipped = skipped + 1
            continue
        end
        table.sort(decals, function(a, b)
            local na, nb = tonumber(a.name), tonumber(b.name)
            if na and nb then
                return na < nb
            end
            if na then
                return true
            end
            if nb then
                return false
            end
            return a.name < b.name
        end)
        local textureIds = {}
        for _, d in ipairs(decals) do
            table.insert(textureIds, d.texture)
        end
        local fbName = instance.Name
        if LocalInventoryData.addFlipbook(fbName, textureIds) then
            imported = imported + 1
            table.insert(names, fbName)
        else
            skipped = skipped + 1
        end
    end
    LocalInventoryData.endBatch()
    return { imported = imported, skipped = skipped, names = names }
end

-- The whole selection serialized as one asset.

function LocalInventoryData.importAssetGroupFromSelection(selectionArray, storeDirs)
    if not selectionArray or #selectionArray == 0 then
        return { imported = 0, skipped = 0 }
    end
    local ok, dataStr = pcall(function()
        local raw = SS:SerializeInstancesAsync(selectionArray)
        local compressed = ES:CompressBuffer(raw, Enum.CompressionAlgorithm.Zstd)
        return buffer.tostring(ES:Base64Encode(compressed))
    end)
    if not ok or not dataStr then
        return { imported = 0, skipped = #selectionArray }
    end
    local name = #selectionArray == 1 and selectionArray[1].Name
        or (selectionArray[1].Name .. " +" .. (#selectionArray - 1))
    local paths = nil
    if storeDirs then
        paths = {}
        for _, inst in ipairs(selectionArray) do
            paths[#paths + 1] = _getParentPath(inst) or "Workspace"
        end
    end
    LocalInventoryData.addAsset(name, dataStr, "Group", nil, paths, #selectionArray)
    return { imported = 1, skipped = 0 }
end

function LocalInventoryData.exportSelectedJSON(entries)
    if not entries or #entries == 0 then
        return "{}"
    end
    local data = { textures = {}, flipbooks = {}, assets = {}, meshframes = {} }
    for _, e in ipairs(entries) do
        if e._type == "asset" then
            local ae = { name = e.name, data = e.data, className = e.className }
            if e.parentPath then
                ae.parentPath = e.parentPath
            end
            if e.paths then
                ae.paths = e.paths
            end
            if e.itemCount then
                ae.itemCount = e.itemCount
            end
            table.insert(data.assets, ae)
        elseif e._type == "meshflipbook" then
            table.insert(data.flipbooks, { name = e.name, textures = e.textures })
        elseif e._type == "meshframes" then
            table.insert(data.meshframes, LocalMeshFrames.exportEntry(e))
        elseif e.id then
            local te = { id = e.id, name = e.name }
            if e.grid then
                te.grid = e.grid
                te.gridRows = e.gridRows
            end
            table.insert(data.textures, te)
        end
    end
    local textureIds = {}
    for _, texture in ipairs(data.textures) do
        table.insert(textureIds, texture.id)
    end
    data.filters = LocalFilters.exportFor(textureIds)
    local ok, json = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    return ok and json or "{}"
end

function LocalInventoryData.exportJSON()
    local ok, json = pcall(function()
        return HttpService:JSONEncode(_snapshot())
    end)
    return ok and json or "{}"
end

-- One save at the end (beginBatch / endBatch), not one per entry.
function LocalInventoryData.importJSON(jsonString)
    if not jsonString or jsonString == "" then
        return { imported = 0 }
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(jsonString)
    end)
    if not ok or typeof(data) ~= "table" then
        return { imported = 0, error = "Invalid JSON" }
    end
    local count = 0
    LocalInventoryData.beginBatch()
    -- Textures by id, flipbooks and assets by name; duplicates skipped.
    if data.textures then
        for _, t in ipairs(data.textures) do
            if t.id and LocalInventoryData.addTexture(tostring(t.id), t.name) then
                count = count + 1
                if sheetShape(t.grid, t.gridRows) then
                    LocalInventoryData.setTextureGrid(t.id, t.grid, t.gridRows)
                end
            end
        end
    end
    if data.flipbooks then
        for _, f in ipairs(data.flipbooks) do
            if f.name and f.textures and #f.textures > 0 then
                if LocalInventoryData.addFlipbook(f.name, f.textures) then
                    count = count + 1
                end
            end
        end
    end
    -- parentPath / paths / itemCount go along, so a group or a path-aware import keeps
    -- its folders.
    if data.assets then
        for _, a in ipairs(data.assets) do
            if a.name and a.data then
                if LocalInventoryData.addAsset(a.name, a.data, a.className, a.parentPath, a.paths, a.itemCount) then
                    count = count + 1
                end
            end
        end
    end
    count = count + LocalMeshFrames.importList(data.meshframes)
    -- After the textures: a filter only takes ids that are in the inventory now.
    local known = {}
    for _, texture in ipairs(_textures) do
        known[texture.id] = true
    end
    LocalFilters.importList(data.filters, function(id)
        return known[id] == true
    end)
    LocalInventoryData.endBatch()
    return { imported = count }
end

LocalInventoryData.clear = _changing(function()
    _textures = {}
    _flipbooks = {}
    _assets = {}
    LocalMeshFrames.loadFromSave(nil)
    LocalFilters.loadFromSave(nil)
    _save()
end)

return LocalInventoryData
