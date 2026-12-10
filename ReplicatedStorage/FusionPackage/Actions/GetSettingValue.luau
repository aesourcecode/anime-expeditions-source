local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

local function getValue(values: { [any]: any }?, ...: string)
    local values = values or {}
    local path = { ... }
    local value = values

    for index, key in path do
        if type(value) ~= "table" then
            return
        end
        value = value[key]
    end
    return value
end

return function(...: string)
    local Dependencies = require(Package.Dependencies)
    local Information = peek(Dependencies.Information) or {}
    local Settings = Information.Settings or {}

    local playerData = peek(Dependencies.PlayerData) or {}
    local dataValue = getValue(playerData.Settings, ...)

    if dataValue == nil then
        dataValue = getValue(Settings.Default, ...)
    end
    return dataValue
end
