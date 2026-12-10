local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    EditEquipmentPrompt = require(Package.Components.Game.SandboxControls.EditEquipmentPrompt)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local equipmentData = scope:Value({})
    local unitStates = scope:UnitProcessor({
        Asset = "Sabo"
    })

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

    table.insert(
        scope,
        task.spawn(function()
            scope:EditEquipmentPrompt({
                UnitStates = unitStates,
                Value = equipmentData,
                OnChange = function(newData)
                    equipmentData:set(newData)
                end
            })
        end)
    )

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
