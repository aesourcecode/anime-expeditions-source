-- Discovered by Gameplay.Client.MountGameHUD's gamemode mount route; its children go into
-- TopGameHUD.
local Fusion = require("@packages/Fusion")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local innerScope = Fusion.innerScope

local Components = {
    BlizzardBadge = require("./BlizzardBadge")
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope: any = innerScope(scope, Fusion, State, Components)

    return {
        BlizzardBadge = scope:BlizzardBadge({})
    }
end
