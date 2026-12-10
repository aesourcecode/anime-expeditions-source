local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    UnitView = require(Package.Components.Game.GameUnitView),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local gameUnitModel, gameUnitData
    Dependencies.CreateMockGame(scope)
    Dependencies.CreateMockGameUnit(scope, "Sparkle", function(model, data)
        gameUnitModel, gameUnitData = model, data
        Dependencies.SelectedInstance:set(model)
    end)

    scope:PrimaryButton({
        Size = UDim2.fromOffset(240, 64),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Parent = target,

        [Fusion.OnEvent("Activated")] = function()
            if peek(Dependencies.SelectedInstance) then
                Dependencies.SelectedInstance:set(nil)
            else
                Dependencies.SelectedInstance:set(gameUnitModel)
            end
        end
    })

    table.insert(
        scope,
        task.spawn(function()
            scope:UnitView({
                UnitStates = Shared.SelectedGameUnitStates,
                Parent = target,
                Visible = Shared.IsGameUnitSelected
            })
            scope:TooltipController({})
        end)
    )

    scope:BindAction("UpgradeGameUnit", function()
        gameUnitData.Upgrade:set(peek(gameUnitData.Upgrade) + 1)
    end)
    scope:BindAction("ToggleAutoAbility", function(ability: string)
        local gamePlayerState = peek(Dependencies.GamePlayerState)
        gamePlayerState.AutoAbilities = gamePlayerState.AutoAbilities or {}
        gamePlayerState.AutoAbilities["1"] = gamePlayerState.AutoAbilities["1"] or {}

        if gamePlayerState.AutoAbilities["1"][ability] then
            gamePlayerState.AutoAbilities["1"][ability] = nil
        else
            gamePlayerState.AutoAbilities["1"][ability] = true
        end
        Dependencies.GamePlayerState:set(gamePlayerState)
    end)

    return function()
        scope:doCleanup()
    end
end
