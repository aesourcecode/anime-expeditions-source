--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- ImageSheetSize: the pixel size of an ImageLabel's image, for spritesheet frame maths. A
-- plugin cannot read ContentImageSize, so the PNG is fetched through the plugin's server
-- and its IHDR header read. Cached per asset id. Plugin only, never in Modules/Part
-- (which ships into users' games): the runtime reads the result from the `_SheetSize`
-- attribute that fetchAndStamp writes.

local Auth = require(script.Parent.Modules.Auth)

local _cache = {} -- assetId(string digits) -> Vector2
local _inflight = {} -- assetId -> { onDone, ... }: one request per id

local M = {}

-- The asset id of a Content ID, or nil for anything else (rbxthumb, http, text).
local function _idOf(contentId)
    if type(contentId) ~= "string" or contentId == "" then
        return nil
    end
    return contentId:match("rbxassetid://(%d+)") or contentId:match("^(%d+)$")
end

-- PNG: signature (8), chunk length (4), chunk type (4), then IHDR's width and height as
-- big-endian uint32 at bytes 17 to 24.
local function _parseIHDR(body)
    if #body < 24 then
        return nil
    end
    if body:sub(13, 16) ~= "IHDR" then
        return nil
    end
    local function u32be(s, p)
        return string.byte(s, p) * 16777216
            + string.byte(s, p + 1) * 65536
            + string.byte(s, p + 2) * 256
            + string.byte(s, p + 3)
    end
    local w, h = u32be(body, 17), u32be(body, 21)
    if w <= 0 or h <= 0 then
        return nil
    end
    return Vector2.new(w, h)
end

-- From the cache only, no request.
function M.get(contentId)
    local id = _idOf(contentId)
    if not id then
        return nil
    end
    return _cache[id]
end

function M.set(contentId, size)
    local id = _idOf(contentId)
    if id and typeof(size) == "Vector2" then
        _cache[id] = size
    end
end

-- Calls onDone(size) or onDone(nil) on any failure or a non-asset id. Calls for one id
-- share a request.
function M.fetch(contentId, onDone)
    local id = _idOf(contentId)
    if not id then
        if onDone then
            onDone(nil)
        end
        return
    end
    if _cache[id] then
        if onDone then
            onDone(_cache[id])
        end
        return
    end
    local queue = _inflight[id]
    if queue then
        if onDone then
            table.insert(queue, onDone)
        end
        return
    end
    queue = onDone and { onDone } or {}
    _inflight[id] = queue
    task.spawn(function()
        local resp = Auth.httpRequest({
            Path = "/asset?id=" .. id,
            Method = "GET",
            Headers = { ["X-Plugin-Token"] = Auth.getPluginToken() }
        })
        _inflight[id] = nil
        local size
        if resp and resp.Success and resp.Body then
            size = _parseIHDR(resp.Body)
        end
        -- Failures are not cached, so they retry on the next call.
        if size then
            _cache[id] = size
        end
        for _, cb in ipairs(queue) do
            pcall(cb, size)
        end
    end)
end

-- Writes `_SheetSize` (Vector2) and `_SheetAsset` (the asset id it belongs to) on the
-- config. A stored size counts only while `_SheetAsset` matches the current image.
function M.fetchAndStamp(item, contentId)
    local id = _idOf(contentId)
    if not id or not item or not item.Parent then
        return
    end
    local cfg = item:FindFirstChild("PartIcleProperties")
    -- Already stamped for this asset (a saved place): seeds the cache and skips the
    -- request.
    if cfg then
        local existingSize = cfg:GetAttribute("_SheetSize")
        local existingAsset = cfg:GetAttribute("_SheetAsset")
        if typeof(existingSize) == "Vector2" and existingAsset == id then
            if not _cache[id] then
                _cache[id] = existingSize
            end
            return
        end
    end
    local function apply(size)
        if not size or not item.Parent then
            return
        end
        local cfg2 = item:FindFirstChild("PartIcleProperties")
        if not cfg2 then
            return
        end
        local cur = cfg2:GetAttribute("_SheetSize")
        local curAsset = cfg2:GetAttribute("_SheetAsset")
        -- Unchanged values are not written again, so selection refreshes add no undo
        -- history.
        if typeof(cur) == "Vector2" and cur.X == size.X and cur.Y == size.Y and curAsset == id then
            return
        end
        cfg2:SetAttribute("_SheetSize", size)
        cfg2:SetAttribute("_SheetAsset", id)
    end
    if _cache[id] then
        apply(_cache[id])
    else
        M.fetch(contentId, apply)
    end
end

function M.clear()
    _cache = {}
    _inflight = {}
end

return M
