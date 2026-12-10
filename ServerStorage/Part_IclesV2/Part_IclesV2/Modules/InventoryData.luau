--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Loads the texture, flipbook and asset library from GitHub, caches it, and answers searches,
    filters, favourites and recents. No UI.
]]

local Log = require(script.Parent.Part.Log)

local HttpService = game:GetService("HttpService")

local VFX_DATA_URL = "https://raw.githubusercontent.com/QwinkleTee/QP2-Public-Assets/main/QP2_TextureLibrary.json"
local FLIPBOOK_URL = "https://raw.githubusercontent.com/QwinkleTee/QP2-Public-Assets/main/MeshFlipbooksLibrary.json"
local ASSETS_URL = "https://raw.githubusercontent.com/QwinkleTee/QP2-Public-Assets/main/assets.json"
local MAX_RETRIES = 3
local MAX_RECENTS = 20

-- The library's categories (the upstream JSON's keywords) in the groups a VFX artist
-- reaches for first. The texture grid and the Filters menu follow this order; a new
-- category sorts after.
local CATEGORY_GROUPS = {
    { name = "Shockwaves", children = { "Impact", "Circle", "Crescents", "Spiral", "Slash" } },
    { name = "Specs / Wisps", children = { "Wisp", "Star", "Rays", "Beam", "Misc" } },
    { name = "Elements", children = { "Fire", "Smoke", "Water", "Wind", "Ground", "Lightning", "Aura" } },
    { name = "Symbols", children = { "Abstract", "Text", "Grids", "UI", "Other" } }
}

-- Category -> its place in that order.
local CATEGORY_RANK = {}
do
    local rank = 0
    for _, group in ipairs(CATEGORY_GROUPS) do
        for _, category in ipairs(group.children) do
            rank += 1
            CATEGORY_RANK[category] = rank
        end
    end
end
local UNRANKED = math.huge

local InventoryData = {}

local _cache = nil -- {array = {}, categories = {}, map = {}}
local _flipbookCache = nil -- array of {name, textures, _type="meshflipbook", _search}
local _assetCache = nil -- array of {name, data, className, keywords, _type="asset", _search}
local _favourites = {} -- set: {[id] = true}
local _recents = {} -- ordered list, newest first
local _plugin = nil
local _loadStatus = "idle" -- "idle" | "loading" | "loaded" | "error"
local _loadError = nil
local _onStatusChange = nil

-- Favourites and recents are saved as a JSON array (a name may hold a comma); a
-- comma-separated value is still read.
function InventoryData.init(pluginRef)
    _plugin = pluginRef
    local saved = _plugin:GetSetting("InventoryFavourites")
    if saved and type(saved) == "string" and saved ~= "" then
        local ok, parsed = pcall(function()
            return HttpService:JSONDecode(saved)
        end)
        if ok and typeof(parsed) == "table" then
            for _, id in ipairs(parsed) do
                if type(id) == "string" or type(id) == "number" then
                    local s = tostring(id)
                    if s ~= "" then
                        _favourites[s] = true
                    end
                end
            end
        else
            for id in saved:gmatch("[^,]+") do
                local trimmed = id:match("^%s*(.+)%s*$")
                if trimmed ~= "" then
                    _favourites[trimmed] = true
                end
            end
        end
    end
    local savedRecents = _plugin:GetSetting("InventoryRecents")
    if savedRecents and type(savedRecents) == "string" and savedRecents ~= "" then
        local ok, parsed = pcall(function()
            return HttpService:JSONDecode(savedRecents)
        end)
        if ok and typeof(parsed) == "table" then
            for _, id in ipairs(parsed) do
                if type(id) == "string" or type(id) == "number" then
                    local s = tostring(id)
                    if s ~= "" then
                        table.insert(_recents, s)
                    end
                end
            end
        else
            for id in savedRecents:gmatch("[^,]+") do
                local trimmed = id:match("^%s*(.+)%s*$")
                if trimmed ~= "" then
                    table.insert(_recents, trimmed)
                end
            end
        end
    end
end

local function notifyStatus()
    if _onStatusChange then
        _onStatusChange(_loadStatus, _loadError)
    end
end

function InventoryData.load()
    if _cache and #_cache.array > 0 then
        _loadStatus = "loaded"
        return true
    end
    _loadStatus = "loading"
    _loadError = nil
    notifyStatus()

    local response
    for attempt = 1, MAX_RETRIES do
        local success, result = pcall(function()
            return HttpService:GetAsync(VFX_DATA_URL)
        end)
        if success then
            response = result
            break
        end
        _loadError = tostring(result)
        if _loadError:lower():find("permission denied") then
            Log.warn(
                "[Part-Icles Inventory] HttpService permission needed. Go to Plugins > Manage Plugins and grant permission."
            )
            break -- No point retrying permission errors
        end
        if attempt < MAX_RETRIES then
            Log.warn("[Part-Icles Inventory] Fetch attempt " .. attempt .. " failed, retrying...")
            task.wait(2 ^ (attempt - 1))
        end
    end

    if not response then
        Log.warn("[Part-Icles Inventory] Failed to fetch texture data:", _loadError)
        _cache = { array = {}, categories = {}, map = {} }
        _loadStatus = "error"
        notifyStatus()
        return false
    end

    local ok, data = pcall(function()
        return HttpService:JSONDecode(response)
    end)
    if not ok or typeof(data) ~= "table" then
        Log.warn("[Part-Icles Inventory] Failed to decode JSON:", data)
        _cache = { array = {}, categories = {}, map = {} }
        _loadStatus = "error"
        _loadError = "JSON decode failed"
        notifyStatus()
        return false
    end

    local array = {}
    local catSet = {}
    local map = {}
    for name, entry in pairs(data) do
        local rawId = entry.Id or ""
        local id = rawId:gsub("rbxassetid://", "")
        local item = {
            id = id,
            name = entry.Name or name,
            keywords = entry.Keywords or {},
            grid = entry.Grid,
            resolution = entry.Resolution,
            fps = entry.FPS
        }
        local parts = { item.name:lower(), item.id }
        for _, kw in ipairs(item.keywords) do
            table.insert(parts, kw:lower())
            catSet[kw] = true
        end
        if item.grid then
            table.insert(parts, tostring(item.grid) .. "x" .. tostring(item.grid))
        end
        item._search = table.concat(parts, " ")
        -- An entry is listed under its first keyword, the one its name starts with.
        item._rank = CATEGORY_RANK[item.keywords[1]] or UNRANKED
        table.insert(array, item)
        map[item.id] = item
    end

    local categories = {}
    for cat in pairs(catSet) do
        table.insert(categories, cat)
    end
    table.sort(categories)

    InventoryData._sortArray(array)
    _cache = { array = array, categories = categories, map = map }
    _loadStatus = "loaded"
    notifyStatus()
    return true
end

-- Reloads all three caches (textures, flipbooks, assets) for the inventory's Refresh.
function InventoryData.reload()
    _cache = nil
    _flipbookCache = nil
    _assetCache = nil
    _loadStatus = "idle"
    _loadError = nil
    InventoryData.loadFlipbooks()
    InventoryData.loadAssets()
    return InventoryData.load()
end

function InventoryData.getLoadStatus()
    return _loadStatus, _loadError
end
function InventoryData.onStatusChange(fn)
    _onStatusChange = fn
end

-- Favourites first, then the library's category order (CATEGORY_GROUPS), then by name.
function InventoryData._sortArray(arr)
    table.sort(arr, function(a, b)
        local aFav = _favourites[a.id] and true or false
        local bFav = _favourites[b.id] and true or false
        if aFav ~= bFav then
            return aFav
        end
        local aRank = a._rank or UNRANKED
        local bRank = b._rank or UNRANKED
        if aRank ~= bRank then
            return aRank < bRank
        end
        return (a.name or "") < (b.name or "")
    end)
end

function InventoryData.getAll()
    if not _cache then
        return {}
    end
    return _cache.array
end

function InventoryData.getCategories()
    if not _cache then
        return {}
    end
    return _cache.categories
end

function InventoryData.getEntry(id)
    if not _cache then
        return nil
    end
    return _cache.map[tostring(id)]
end

function InventoryData.getCount()
    if not _cache then
        return 0
    end
    return #_cache.array
end

-- The categories in CATEGORY_GROUPS' groups; any other falls into "Other".
function InventoryData.getGroupedCategories()
    if not _cache then
        return {}
    end
    local groups = {}
    local assigned = {}
    for _, groupDef in ipairs(CATEGORY_GROUPS) do
        local matched = {}
        for _, kw in ipairs(groupDef.children) do
            for _, cat in ipairs(_cache.categories) do
                if cat == kw then
                    table.insert(matched, cat)
                    assigned[cat] = true
                end
            end
        end
        if #matched > 0 then
            table.insert(groups, { name = groupDef.name, children = matched })
        end
    end
    local other = {}
    for _, cat in ipairs(_cache.categories) do
        if not assigned[cat] then
            table.insert(other, cat)
        end
    end
    if #other > 0 then
        table.insert(groups, { name = "Other", children = other })
    end
    return groups
end

-- tab: "All" | "Static" | "Flipbook" | "Favourites". categories: nil for all, or a set
-- {[name] = true}; an entry matches any of them. query: words that must all appear.
function InventoryData.search(query, categories, tab)
    if not _cache then
        return {}
    end

    local results = {}
    local q = query and query:lower():match("^%s*(.+)%s*$") or ""
    local hasFilter = categories and next(categories) ~= nil

    for _, item in ipairs(_cache.array) do
        if tab == "Static" and item.grid then
            continue
        end
        if tab == "Flipbook" and not item.grid then
            continue
        end
        if tab == "Favourites" and not _favourites[item.id] then
            continue
        end

        if hasFilter then
            local found = false
            for _, kw in ipairs(item.keywords) do
                if categories[kw] then
                    found = true
                    break
                end
            end
            if not found then
                continue
            end
        end

        if q ~= "" then
            local miss = false
            for token in q:gmatch("%S+") do
                if not item._search:find(token, 1, true) then
                    miss = true
                    break
                end
            end
            if miss then
                continue
            end
        end

        table.insert(results, item)
    end

    return results
end

function InventoryData.isFavourite(id)
    return _favourites[tostring(id)] == true
end

function InventoryData.toggleFavourite(id)
    id = tostring(id)
    if _favourites[id] then
        _favourites[id] = nil
    else
        _favourites[id] = true
    end
    if _plugin then
        local ids = {}
        for fid in pairs(_favourites) do
            table.insert(ids, fid)
        end
        _plugin:SetSetting("InventoryFavourites", HttpService:JSONEncode(ids))
    end
    if _cache then
        InventoryData._sortArray(_cache.array)
    end
end

function InventoryData.getFavouriteCount()
    local n = 0
    for _ in pairs(_favourites) do
        n = n + 1
    end
    return n
end

function InventoryData.addRecent(id)
    id = tostring(id)
    for i, rid in ipairs(_recents) do
        if rid == id then
            table.remove(_recents, i)
            break
        end
    end
    table.insert(_recents, 1, id)
    while #_recents > MAX_RECENTS do
        table.remove(_recents)
    end
    if _plugin then
        _plugin:SetSetting("InventoryRecents", HttpService:JSONEncode(_recents))
    end
end

function InventoryData.getRecents()
    local results = {}
    for _, id in ipairs(_recents) do
        -- Textures first, then flipbooks, then assets by name.
        local entry = _cache and _cache.map[id]
        if not entry and _flipbookCache then
            for _, fb in ipairs(_flipbookCache) do
                if fb.name == id then
                    entry = fb
                    break
                end
            end
        end
        if not entry and _assetCache then
            for _, asset in ipairs(_assetCache) do
                if asset.name == id then
                    entry = asset
                    break
                end
            end
        end
        if entry then
            table.insert(results, entry)
        end
    end
    return results
end

function InventoryData.getRecentCount()
    return #_recents
end

-- Only a filled cache returns early: after a failed first fetch the next call fetches
-- again.
function InventoryData.loadFlipbooks()
    if _flipbookCache and #_flipbookCache > 0 then
        return true
    end
    local response
    for attempt = 1, MAX_RETRIES do
        local ok, result = pcall(function()
            return HttpService:GetAsync(FLIPBOOK_URL)
        end)
        if ok then
            response = result
            break
        end
        if attempt < MAX_RETRIES then
            task.wait(2 ^ (attempt - 1))
        end
    end
    if not response then
        _flipbookCache = {}
        return false
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(response)
    end)
    if not ok or typeof(data) ~= "table" then
        _flipbookCache = {}
        return false
    end
    local entries = data.flipbooks or data -- {flipbooks = [...]} or a bare array
    local arr = {}
    for _, entry in ipairs(entries) do
        if entry.name and entry.textures then
            table.insert(arr, {
                name = entry.name,
                textures = entry.textures,
                _type = "meshflipbook",
                _search = entry.name:lower()
            })
        end
    end
    table.sort(arr, function(a, b)
        return (tonumber(a.name) or 0) < (tonumber(b.name) or 0)
    end)
    _flipbookCache = arr
    return true
end

function InventoryData.searchFlipbooks(query)
    if not _flipbookCache then
        return {}
    end
    local q = query and query:lower():match("^%s*(.+)%s*$") or ""
    if q == "" then
        return _flipbookCache
    end
    local results = {}
    for _, item in ipairs(_flipbookCache) do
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

function InventoryData.getFlipbookCount()
    return _flipbookCache and #_flipbookCache or 0
end

-- Like loadFlipbooks: only a filled cache returns early.
function InventoryData.loadAssets()
    if _assetCache and #_assetCache > 0 then
        return true
    end
    local response
    for attempt = 1, MAX_RETRIES do
        local ok, result = pcall(function()
            return HttpService:GetAsync(ASSETS_URL)
        end)
        if ok then
            response = result
            break
        end
        if attempt < MAX_RETRIES then
            task.wait(2 ^ (attempt - 1))
        end
    end
    if not response then
        _assetCache = {}
        return false
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(response)
    end)
    if not ok or typeof(data) ~= "table" then
        _assetCache = {}
        return false
    end
    local arr = {}
    -- { assets = [{name, data, className}, ...] } or a bare array
    local assetList = data.assets or data
    if typeof(assetList) == "table" then
        for _, entry in ipairs(assetList) do
            if entry.name and entry.data then
                table.insert(arr, {
                    name = entry.name,
                    data = entry.data,
                    className = entry.className or "Instance",
                    _type = "asset",
                    _search = (entry.name .. " " .. (entry.className or "")):lower()
                })
            end
        end
    end
    table.sort(arr, function(a, b)
        return a.name:lower() < b.name:lower()
    end)
    _assetCache = arr
    return true
end

function InventoryData.searchAssets(query)
    if not _assetCache then
        return {}
    end
    local q = query and query:lower():match("^%s*(.+)%s*$") or ""
    if q == "" then
        return _assetCache
    end
    local results = {}
    for _, item in ipairs(_assetCache) do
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

function InventoryData.getAssetCache()
    return _assetCache or {}
end
function InventoryData.getAssetCount()
    return _assetCache and #_assetCache or 0
end

return InventoryData
