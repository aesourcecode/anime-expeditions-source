local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    UnitSpectate = require(Package.Components.Game.UnitSpectate),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local selectedIndex = scope:Value(1)
    local modes = {
        [1] = "Default",
        [2] = "Dynamic Third Person",
        [3] = "Side View",
        [4] = "Dynamic Front Camera",
        [5] = "Dynamic First Person",
        [6] = "Top-down View"
    }

    scope:UnitSpectate({
        SelectedIndex = selectedIndex,
        SpectatorModes = modes,
        OnPrevious = function()
            local index = peek(selectedIndex) - 1
            if index < 1 then
                index = #modes
            end
            selectedIndex:set(index)
        end,
        OnNext = function()
            local index = peek(selectedIndex) % #modes + 1
            selectedIndex:set(index)
        end,
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
