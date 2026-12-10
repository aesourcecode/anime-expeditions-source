local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    GameBosses = require(Package.Components.Processors.GameBosses),
    ReplicaEnemy = require(Package.Components.Processors.ReplicaEnemy),
    Block = require(Package.Components.Base.Block),
    BossHealthBar = require(Package.Components.Base.Bar.BossHealth)
}

type Properties = Block.Properties & {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local bossArray = scope:GameBosses({
        RequireGameID = false
    })
    local displayedBoss = scope:KeyOf(bossArray, 1)
    local hasBoss = scope:IsValid(displayedBoss)

    -- Styling
    local _intro = scope:Intro(12)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Computed(function(use, scope: typeof(scope))
                if use(hasBoss) then
                    return scope:BossHealthBar({
                        EnemyStates = scope:ReplicaEnemy({ Enemy = displayedBoss })
                    })
                end
            end)
        }
    }))
end
