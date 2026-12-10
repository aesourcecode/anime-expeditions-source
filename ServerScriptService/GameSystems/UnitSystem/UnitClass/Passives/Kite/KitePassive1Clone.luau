local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
At the start of a wave or after {1} seconds swap to random weapon:
- $KitePassive2
- $KitePassive3
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local rollInterval = parameters[1]

    local newTimer = unit:GetTimer(script.Name, {
        Interval = rollInterval,
        FillGradient = "Blue",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)
    unit:StopAttack()

    unit.WeaponList = { "Scythe", "Rifle" }

    local transformationMaid = Maid.new()
    unit.KiteTransformationMaid = transformationMaid
    maid:Add(transformationMaid)

    maid:Add(task.defer(function()
        local function rollWeapon()
            if #unit.WeaponList == 0 then
                return
            end
            local randomIndex = math.random(1, #unit.WeaponList)
            local rolledWeapon = unit.WeaponList[randomIndex]

            newTimer:ResetStartTime()
            transformationMaid:Destroy()
            unit:GetSignal("RollWeapon"):Fire(rolledWeapon)
        end

        maid:Add(newTimer.Ticked:Connect(function()
            rollWeapon()
        end))

        maid:Add(gameClass.WaveStarted:Connect(function()
            rollWeapon()
        end))

        maid:Add(unit:GetSignal("RerollWeapon"):Connect(function()
            rollWeapon()
        end))

        rollWeapon()
    end))
end
