local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    After {1} attacks, Dark Mage will cycle to his next element:
    - Attack 1 (Ice) - Cone AoE (Size: {2})
    - Attack 2 (Lightning) - Circle AoE (Size: {3})
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local _currentMode = nil
    local interval = parameters[1] or 3
    local totalExecutions = 0 -- interval + 1

    local modes = {
        [1] = {
            Name = "Ice",
            HitboxType = "Circle",
            HitboxSize = parameters[2] or 10,

            FillGradient = "Rare"
        },

        [2] = {
            Name = "Lightning",
            HitboxType = "Cone",
            HitboxSize = parameters[3] or 10,

            FillGradient = "BrightPurple"
        }
    }

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = interval,

        FillGradient = "White",
        TooltipTitle = `None`,
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    local function changeMode()
        -- Reset
        newCounter:Empty()
        newCounter.Maid.Override = nil

        -- Current Mode info
        local cycle = math.floor(totalExecutions / interval)
        local attackIndex = (cycle % #modes) + 1
        local modeInfo = modes[attackIndex]

        -- Next Mode info
        local nextCycle = math.floor((totalExecutions + interval) / interval)
        local nextAttackIndex = (nextCycle % #modes) + 1
        local nextModeInfo = modes[nextAttackIndex]

        newCounter:SetFillGradient(modeInfo.FillGradient)
        newCounter:SetTooltipTitle(modeInfo.Name)

        -- Override hitbox
        local override = unit:SetOverridedBaseStats({
            HitboxType = modeInfo.HitboxType,
            HitboxSize = modeInfo.HitboxSize
        })
        newCounter.Maid.Override = override

        -- Send signal
        unit:GetSignal("ModeChanged"):Fire(modeInfo.Name)
    end

    -- Enter first mode on spawn
    maid:Add(task.defer(function()
        changeMode()
    end))

    -- Increase meter
    maid:Add(unit.AttackEnded:Connect(function()
        newCounter:Add(1)
    end :: UnitClass.AttackListener))

    maid:Add(newCounter.Increased:Connect(function(increase)
        totalExecutions += increase
    end))

    -- Change mode on meter maxed
    maid:Add(newCounter.Maxed:Connect(function()
        changeMode()
    end))
end
