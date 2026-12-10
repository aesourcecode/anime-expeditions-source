local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    Placement = require(Package.Components.Game.Placement),
    UnitView = require(Package.Components.Game.GameUnitView),
    GameUnitDrag = require(Package.Components.Game.GameUnitDrag),
    GameUnitRelocate = require(Package.Components.Game.GameUnitRelocate),
    GameUnitTooltips = require(Package.Components.Game.GameUnitTooltips),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.CreateMockGame(scope)
    Dependencies.CreateMockGameUnit(scope, "Ichiraku", function(model, data)
        Dependencies.SelectedInstance:set(model)
    end)
    Dependencies.SetupMockHoverable(scope)
    Dependencies.SetupMockSelectable(scope)
    Dependencies.BindMockInput(scope)

    table.insert(
        scope,
        task.spawn(function()
            scope:UnitView({
                UnitStates = Shared.SelectedGameUnitStates,
                Parent = target,
                Visible = Shared.IsGameUnitSelected
            })

            scope:TooltipController({})
            scope:GameUnitTooltips({})
            scope:GameUnitRelocate({})
            scope:GameUnitDrag({})

            scope:BottomHUD({
                Parent = target
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
