local Package = script:FindFirstAncestor("FusionPackage")
local Equipment = require(Package.Components.Menu.DesignedMenus.Equipment)
local Fixtures = require(Package.Stories.DesignedMenus.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope then Fusion.innerScope(parentScope, Fusion, State) else Fusion.scoped(Fusion, State)
    Equipment(scope, {
        Parent = target,
        Data = scope:Value(Fixtures.Create("Equipment", "Default")),
        DeviceScale = scope:DeviceScale(),
        OnAction = function() end,
        OnClose = function() end
    })
    return function()
        scope:doCleanup()
    end
end
