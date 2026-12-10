local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
- Transforms into True Despair Form
- Increase Damage by +{1}% and set Range to {2}
- $Oppression applied by this unit now lasts permanently and increases its potency by {3}%
- This unit can now target outside its range
]]

local TRANSFORMATION_NAME = "UlquiorraTrueDespair"
local OPPRESSION_NAME = "Oppression"

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, _abilityMaid: Maid.Class, _cooldown: CooldownClass.Class)
    local damageBuff = parameters[1] and parameters[1] / 100 or 0.1
    local range = parameters[2] or unit:GetStat("Range")
    local potencyBuff = parameters[3] and parameters[3] / 100 or 0.1

    -- One-time use comes from the sheet (Uses 1). Re-activating would replace the ability
    -- maid, so a unit that already transformed (e.g. its uses refilled by a restart)
    -- keeps it and skips the replay
    if unit.Maid.UlquiorraTrueDespair then
        return
    end

    -- Lives on the unit's maid so it outlasts the ability maid (e.g. if abilities get
    -- disabled)
    local despairMaid = Maid.new()
    unit.Maid.UlquiorraTrueDespair = despairMaid

    local function empowerOppression(oppressionParameters: any): ()
        oppressionParameters.Duration = math.huge
        oppressionParameters.Potency = (oppressionParameters.Potency or 0) + potencyBuff
    end

    unit:Transform({
        TransformationName = TRANSFORMATION_NAME,
        CancelAttack = true,
        Maid = despairMaid
    }, function()
        despairMaid:Add(unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageBuff,
            SourceText = "$" .. script.Name
        }))
        despairMaid:Add(unit:SetOverridedBaseStats({ Range = range }))
        despairMaid:Add(unit:SetOverridedStats({ TargetRange = math.huge }))

        -- Oppression applied from now on
        despairMaid:Add(unit:BeforeStatusEffectApplied(function(effectParameters)
            if effectParameters.EffectName ~= OPPRESSION_NAME then
                return
            end
            empowerOppression(effectParameters)
        end))

        -- Oppression already active; the effect re-reads Duration every frame
        for _, statusEffect in unit.AppliedStatusEffects do
            if statusEffect.EffectName ~= OPPRESSION_NAME then
                continue
            end
            statusEffect.Duration = math.huge
            empowerOppression(statusEffect.Parameters)
        end
    end)
end

return Ability
