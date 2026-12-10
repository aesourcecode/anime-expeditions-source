local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local ClientDataMock = require(Package.ClientData.Mock)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ReplicaEnemy = require(Package.Components.Processors.ReplicaEnemy),
    EnemyHealthBar = require(Package.Components.Base.Bar.EnemyHealth),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local health = scope:Value(40)
    local overhealth = scope:Value(0)
    local shield = scope:Value(0)
    local modifiers = {}

    for modifier in Dependencies.Information.EnemyModifiers.List do
        table.insert(modifiers, modifier)
    end

    local enemyData = {
        Health = health,
        MaxHealth = 100,
        Overhealth = overhealth,
        DecayedHealth = 20,
        Shield = shield,
        StatusEffects = {
            Fire = 2,
            Bleed = 2
        },
        Modifiers = modifiers,
        Resistances = {
            Flame = -54,
            Gale = 54,
            Hydro = 54
        },

        Name = "Test Enemy",
        BattlepassEXP = "BattlepassEXP"
    }
    ClientDataMock.BindCollection(scope, ClientData.Enemies, { PreviewEnemy = enemyData })

    scope:EnemyHealthBar({
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        EnemyStates = scope:ReplicaEnemy({ Enemy = "PreviewEnemy" }),
        -- HealthColor = Colors.Green,
        Detailed = true,
        Parent = target
    })
    scope:TooltipController({})

    -- table.insert(scope, task.delay(0.1, function() while peek(shield) > 0 do
    -- shield:set(peek(shield) - 1) task.wait(0.5) end end)) table.insert(scope,
    -- task.delay(1, function() shield:set(0) end))
    table.insert(
        scope,
        task.delay(1.5, function()
            -- health:set(50) overhealth:set(25)
        end)
    )
    table.insert(
        scope,
        task.delay(2.5, function()
            -- health:set(50) overhealth:set(25)
        end)
    )

    return function()
        scope:doCleanup()
    end
end
