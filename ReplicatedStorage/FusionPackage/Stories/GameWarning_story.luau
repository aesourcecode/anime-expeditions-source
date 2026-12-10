local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    GameWarning = require(Package.Components.Game.GameWarning)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.CreateMockGame(scope)

    table.insert(
        scope,
        task.spawn(function()
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    scope:GameWarning({
                        Text = "Watch out, a boss has spawned!",
                        SubText = "Defeat it before it destroys your payload!",
                        -- StartTime = peek(gameTime),
                        EndTime = 5
                    })
                    -- scope:GameWarning { Text = "Enemies Incoming!", SubText = "You can
                    -- rearrange your unit placements before the game starts.", Label =
                    -- "NOTICE!", Icon = "Shield", --StartTime = peek(gameTime), Color =
                    -- Colors.DeepBlue, EndTime = 10, }
                }
            }
        end)
    )

    return function()
        scope:doCleanup()
    end
end
