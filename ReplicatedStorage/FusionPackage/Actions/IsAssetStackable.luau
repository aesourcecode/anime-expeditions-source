local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

return function(assetName: string?)
    local Dependencies = require(Package.Dependencies)
    local Information = peek(Dependencies.Information) or {}
    local Assets = Information.Assets or {}
    local assetInfo = Assets[assetName] or {}
    local assetType = assetInfo.Type

    -- if assetInfo.NotStackable == true then return false end

    local typeInfo = Information.AssetTypes[assetType] or {}
    return typeInfo.Stackable == true
end
