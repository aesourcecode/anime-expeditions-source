local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    HitboxIndicator = require(Package.Components.Game.HitboxIndicator),
    RangeIndicator = require(Package.Components.Game.RangeIndicator),
    ZoneIndicator = require(Package.Components.Game.ZoneIndicator),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local character = Actions.GetAssetModel("Sabo"):Clone()
    character:PivotTo(
        CFrame.lookAt(
            workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -12).Position,
            workspace.CurrentCamera.CFrame.Position
        )
    )
    character.Parent = workspace
    table.insert(scope, character)

    scope:New "Folder" {
        Parent = workspace,

        [Children] = {
            scope:HitboxIndicator({
                Type = "Cone",
                Range = 20,
                Size = 60,
                Gradient = Colors.Gradients.Blood,
                Parent = character,
                UseFallback = true
            }),
            scope:RangeIndicator({
                Range = 20,
                Color = Colors.IndicatorBlue,
                Parent = character
            })
            -- scope:ZoneIndicator { Size = 20, Parent = character, }
        }
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
