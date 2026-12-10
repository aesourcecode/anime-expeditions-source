local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    FishingPrompt = require(Package.Components.Fishing.FishingPrompt),
    FishObtainedPrompt = require(Package.Components.Fishing.FishObtainedPrompt),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local _playerData = peek(Dependencies.PlayerData)

            -- playerData.FishingRodData = { RecyclingRod = { Asset = "RecyclingRod",
            -- Equipped = true, }, }

            Dependencies.BindMockInput(scope)

            scope:FishingPrompt({
                Parent = target,

                OnResult = function()
                    scope:FishObtainedPrompt({
                        Data = {
                            Asset = "Fish1"
                        }
                    })
                end
            })
            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end
