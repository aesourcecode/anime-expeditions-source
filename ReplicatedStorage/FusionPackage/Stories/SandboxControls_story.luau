local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    SandboxControls = require(Package.Components.Game.SandboxControls)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.GameState = {
        Parameters = {
            MapName = "Dressrosa",
            ActName = "Act One",
            Gamemode = "Story",
            Difficulty = "Hard"
        },
        BaseHealth = 3,
        Wave = 8,
        EnemyCount = 14,
        GameSpeed = 1
    }
    Dependencies.GameModifiers = {
        Resistance = true,
        BossWaves = true,
        Speedy = true,
        UpgradeCap = true
    }

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:SandboxControls({})
        }
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
