local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    UnitAscension = require(Package.Components.Menu.UnitAscension),
    AscensionTooltip = require(Package.Components.Tooltips.Base.Ascension),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    peek(Dependencies.PlayerData).UnitData["31"].Ascension = 1

    scope:UnitAscension({
        UnitID = "31",
        Parent = target
    })
    scope:TooltipController({})

    -- table.insert(scope, task.spawn(function() scope:New "Frame" { Size =
    -- UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = target,

    --      [Children] = {
    --          scope:AscensionTooltip {
    --              Ascension = 2,
    --          }
    --      }
    --  } end))

    scope:BindAction("NormalizeShinyUnits", function()
        task.wait(1)
        return true
    end)

    return function()
        scope:doCleanup()
    end
end
