local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local Portal = {}

local Portals = {}
for _, module in script:GetChildren() do
    Portals[module.Name] = require(module)
end

function Portal.new(params: GameClass.Parameters?)
    local portalData = params.PortalData
    local portalAsset = portalData and portalData.Asset

    if portalAsset and Portals[portalAsset] then
        return Portals[portalAsset].new(params)
    else
        return Portals.BasePortal.new(params)
    end
end

return Portal
