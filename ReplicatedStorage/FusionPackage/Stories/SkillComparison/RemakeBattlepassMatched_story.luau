local Package = script:FindFirstAncestor("FusionPackage")
local Battlepass = require(Package.Components.Menu.DesignedMenus.Battlepass)
local Fixtures = require(Package.Stories.DesignedMenus.Fixtures)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope then Fusion.innerScope(parentScope, Fusion, State) else Fusion.scoped(Fusion, State)
    Battlepass(scope, {
        Parent = target,
        Data = scope:Value(Fixtures.Create("Battlepass", "Default")),
        DeviceScale = scope:DeviceScale(),
        OnAction = function() end,
        OnClose = function() end
    })
    return function()
        scope:doCleanup()
    end
end
