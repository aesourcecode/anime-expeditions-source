local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope)
    local gamePlayer = ClientData.GamePlayer:View(scope)

    return {
        Keys = gamePlayer:Keys("SessionRewards"),
        ReadReward = function(rowScope, key)
            local reward = ClientData.GamePlayer:At(rowScope, "SessionRewards", key)
            return {
                Asset = reward:Value("Asset"),
                Amount = reward:Value("Amount"),
                Shiny = reward:Value("Shiny")
            }
        end
    }
end
