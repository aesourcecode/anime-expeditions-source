local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    StatReroll = require(Package.Components.Menu.StatReroll),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local possibleGrades = { "C-", "C", "C+", "B-", "B", "B+", "A-", "A", "A+", "S", "SS", "SSS", "Z" }

    local playerData = peek(Dependencies.PlayerData)
    playerData.Settings = {
        StatFiltering = {
            Damage = {
                Z = true,
                SSS = true,
                SS = true,
                S = true
            },
            SPA = {
                Z = true,
                SSS = true,
                SS = true,
                S = true
            },
            Range = {
                Z = true,
                SSS = true,
                SS = true,
                S = true
            }
        }
    }
    playerData.ItemData.StatReroll = {
        Amount = 100
    }
    playerData.ItemData.StatLock = {
        Amount = 1
    }

    scope:StatReroll({
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("ToggleStatFilter", function(statName: string, statGrade: string, newValue: boolean)
        playerData.Settings.StatFiltering[statName][statGrade] = newValue
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("RerollStatPotential", function(unitId: string, lockedStats: { string }, currentPotential)
        local unitData = playerData.UnitData[unitId]
        local lockedStats = lockedStats or {}

        for _, stat in { "Damage", "Range", "SPA" } do
            if lockedStats[stat] then
                continue
            end

            unitData.StatPotential[stat] = {
                Potential = possibleGrades[math.random(#possibleGrades)],
                Range = math.random()
            }
        end

        unitData.StatRollAmount = (unitData.StatRollAmount or 0) + 1
        Dependencies.PlayerData:set(playerData)

        return unitData.StatPotential
    end)

    return function()
        scope:doCleanup()
    end
end
