local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local TopBarButton = require(Package.Components.HUD.TopBar.Button)
local TopBarDropdownMenu = require(Package.Components.HUD.TopBar.DropdownMenu)
local Components = {
    TopBarButton = require(Package.Components.HUD.TopBar.Button),
    TopBarDropdownMenu = require(Package.Components.HUD.TopBar.DropdownMenu)
}

type Properties = TopBarButton.Properties & TopBarDropdownMenu.Properties & {}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local isOpen = scope:Value(false)

    return scope:TopBarButton(Utils.merge(props, {
        Selected = isOpen,

        [OnEvent("Activated")] = function()
            isOpen:set(not peek(isOpen))
        end,

        Overlay = scope:Computed(function(use, scope: typeof(scope))
            if use(isOpen) then
                return scope:TopBarDropdownMenu({
                    Actions = props.Actions,
                    OnActionActivated = function(...)
                        task.spawn(props.OnActionActivated, ...)
                        isOpen:set(false)
                    end
                })
            end
        end)
    }))
end
