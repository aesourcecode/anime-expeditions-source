local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    FishingMenu = require(Package.Components.Fishing.FishingMenu),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local playerData = peek(Dependencies.PlayerData)

            playerData.Index = {
                Fish = {}
            }

            for itemName, itemInfo in Dependencies.Information.Items do
                playerData.Index.Fish[itemName] = {
                    Obtained = math.random() > 0.5,
                    Length = math.random(),
                    Quality = math.random(),
                    Count = math.random(1, 100)
                }
            end

            scope:FishingMenu({
                Page = "FishingIndex",
                Parent = target
            })
            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end
