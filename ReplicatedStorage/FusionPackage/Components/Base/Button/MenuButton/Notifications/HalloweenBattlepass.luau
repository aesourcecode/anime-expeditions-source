local Fusion = require("@packages/Fusion")

local HasBattlepassNotification = require(script.Parent.Battlepass)

return function(scope: Fusion.Scope, button: Fusion.Value<GuiObject?>)
    return HasBattlepassNotification(scope, button, {
        DataKey = "HalloweenEvent"
    })
end
