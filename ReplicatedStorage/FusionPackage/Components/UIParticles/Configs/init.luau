-- Put data-only preset ModuleScripts beneath this module, optionally in Folders. Keys are
-- relative paths, for example "FeatherSweep" or "Events/Sparkles".
local RunService = game:GetService("RunService")
local Configs = {}
local cache: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function copy(value: any, visiting: { [any]: boolean }?): any
    if typeof(value) ~= "table" then
        return value
    end
    assert(getmetatable(value) == nil, "A particle config must be a plain data table")
    local seen = visiting or {}
    assert(not seen[value], "A particle config cannot contain cycles")
    seen[value] = true
    local result = {}
    for key, item in value do
        assert(type(key) == "string" or type(key) == "number", "Invalid particle config key")
        result[key] = copy(item, seen)
    end
    seen[value] = nil
    return result
end

local function find(key: string): ModuleScript
    assert(type(key) == "string" and #key > 0 and #key <= 240, "Preset must be a nonempty config key")
    assert(not key:find("//", 1, true) and key:sub(1, 1) ~= "/" and key:sub(-1) ~= "/", "Invalid config key: " .. key)
    local current: Instance = script
    for segment in key:gmatch("[^/]+") do
        assert(segment ~= "." and segment ~= "..", "Invalid config key: " .. key)
        local found: Instance? = nil
        for _, child in current:GetChildren() do
            if child.Name == segment then
                assert(found == nil, "Duplicate config name in " .. current:GetFullName() .. ": " .. segment)
                found = child
            end
        end
        assert(found, "Unknown UI particle preset: " .. key .. ". Use Particle Studio > Export > Use in game.")
        assert(current == script or current:IsA("Folder"), "Config groups must be Folders")
        current = found :: Instance
    end
    assert(current:IsA("ModuleScript"), "Config key does not point to a ModuleScript: " .. key)
    return current :: ModuleScript
end

function Configs.List(): { string }
    local names = {}
    local function visit(parent: Instance, prefix: string)
        local seen = {}
        for _, child in parent:GetChildren() do
            if child:IsA("Folder") or child:IsA("ModuleScript") then
                assert(not seen[child.Name], "Duplicate config name in " .. parent:GetFullName() .. ": " .. child.Name)
                seen[child.Name] = true
                if child:IsA("Folder") then
                    visit(child, prefix .. child.Name .. "/")
                else
                    table.insert(names, prefix .. child.Name)
                end
            end
        end
    end
    visit(script, "")
    table.sort(names)
    return names
end

function Configs.Get(key: string): { [string]: any }
    local module = find(key)
    local revision = module:GetAttribute("ParticleStudioRevision")
    local entry = cache[module]
    if not entry or entry.Revision ~= revision then
        local value
        if RunService:IsStudio() then
            -- A fresh clone avoids Roblox's require cache after a Studio source edit.
            -- Configs are data only and do not depend on script.Parent or siblings.
            local temporary = assert(module:Clone(), "Config ModuleScripts must be Archivable")
            local ok, result = pcall(require, temporary)
            temporary:Destroy()
            assert(ok, "Could not load UI particle preset " .. key .. ": " .. tostring(result))
            value = result
        else
            value = require(module)
        end
        assert(typeof(value) == "table", "UI particle preset " .. key .. " must return a config table")
        entry = { Revision = revision, Value = copy(value) }
        cache[module] = entry
    end
    -- Callers can customize a returned copy without changing future emitters.
    return copy(entry.Value)
end

function Configs.Refresh(key: string?)
    assert(RunService:IsStudio(), "Configs.Refresh is for Studio source edits; use Config states for in-game changes")
    if key then
        cache[find(key)] = nil
    else
        table.clear(cache)
    end
end

return Configs
