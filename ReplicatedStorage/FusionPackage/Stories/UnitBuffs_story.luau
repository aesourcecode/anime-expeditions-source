local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    UnitBuffsPrompt = require(Package.Components.Prompts.UnitBuffs),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local unitId = 1
    local _unitData = scope:KeyOf(Dependencies.UnitData, scope:ToString(unitId))
    local upgrade = scope:Value(0)

    Dependencies.Buffs = {
        ["1"] = {}
    }
    Dependencies.MeterData = {
        ["1"] = {
            {
                DisplayName = "Mana",
                Value = 65,
                MaxValue = 100,

                FillGradient = "Cyan",
                TooltipTitle = "Mana",
                TooltipDescription = `At 100 Mana, Elf Mage will unleash Destructive Lightning: Judradjim.`
            }
        }
    }

    Dependencies.GameState = Dependencies.GameState or {}
    Dependencies.GameState.SessionTime = scope:Value(os.time())

    for i = 1, 1 do
        Dependencies.Buffs["1"][tostring(i)] = {
            Stat = "CritChance",
            Value = 1,
            Type = "Add",
            Duration = 10,
            StartTime = os.time()
        }
    end
    Dependencies.Buffs["1"][tostring(2)] = {
        Stat = "Unbound",
        Value = 1,
        Type = "Multiply",
        Source = "$Unbound"
    }

    table.insert(
        scope,
        task.spawn(function()
            while true do
                Dependencies.GameState.SessionTime:set(os.time())
                task.wait(0.5)
            end
        end)
    )

    scope:UnitBuffsPrompt({
        GameUnitID = "1",
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("UpgradeGameUnit", function()
        upgrade:set(peek(upgrade) + 1)
    end)

    return function()
        scope:doCleanup()
    end
end
