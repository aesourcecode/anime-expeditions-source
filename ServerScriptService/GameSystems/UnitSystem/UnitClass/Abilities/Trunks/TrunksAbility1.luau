local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
    On activation:
    - This unit will $TrunksTransform  for {5} seconds
    - Decreases $TrunksPassive1 attacks required by {1}
    - Increases $TrunksPassive2 $FollowUpAttack damage by {2}%
    - Decrease SPA by {3}%
    - Increase RNG by {4}%
]]

local Ability = {}

local function getTransformationName(unit: UnitClass.Class)
    local transformationName = "TrunksTransformation"
    local skinName = unit:GetSkinName()

    if skinName == "TrunksBallinSkin" then
        transformationName = "TrunksBallinTransformation"
    end

    return transformationName
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local duration = parameters[5] or 5
    local buffs = {
        SPA = parameters[3] and -parameters[3] / 100 or -0.1,
        Range = parameters[4] and parameters[4] / 100 or 0.1
    }

    local function transformationCallback()
        for statName, multi in buffs do
            abilityMaid:Add(unit:ApplyBuff(unit, {
                Value = multi,
                Stat = statName,
                Duration = duration,
                Type = "Multiply",
                SourceText = "$" .. script.Name
            }))
        end
    end

    local transformationData = {
        TransformationName = getTransformationName(unit),
        SkillName = "Skill5",
        CancelAttack = true,
        Maid = abilityMaid
    }
    unit:Transform(transformationData, transformationCallback)

    local newTimer = unit:GetTimer(script.Name, {
        -- Reverse = true,
        Interval = duration,
        FillGradient = "Gold",
        Passive = parameters.Passive
    })
    abilityMaid:Add(newTimer)

    abilityMaid:Add(newTimer.Ticked:Once(function()
        abilityMaid:Destroy()
        unit:ResetTransformation()
    end))
end

return Ability
