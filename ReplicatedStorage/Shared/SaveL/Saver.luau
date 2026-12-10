-- LightingPresets (ModuleScript)
local LightingPresets = {}

local store = {}

function LightingPresets.Save(name, data)
    assert(type(name) == "string", "preset name must be a string")
    assert(type(data) == "table", "preset data must be a table")
    store[name] = data
    return data
end

function LightingPresets.Get(name)
    return store[name]
end

function LightingPresets.Has(name)
    return store[name] ~= nil
end

function LightingPresets.Remove(name)
    store[name] = nil
end

function LightingPresets.List()
    local names = {}
    for name in pairs(store) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

return LightingPresets
