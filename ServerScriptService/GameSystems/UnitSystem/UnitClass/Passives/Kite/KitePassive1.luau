local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
At the start of a wave or after {1} seconds swap to random weapon:
- $KitePassive2
- $KitePassive3
- $KitePassive4
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local rollInterval = parameters[1]
    local rollCount = 0
    local rollsToUnlockMace = 3

    local newTimer = unit:GetTimer(script.Name, {
        Interval = rollInterval,
        FillGradient = "Blue",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)
    unit:StopAttack()

    unit.WeaponList = { "Scythe", "Rifle", "Mace" }

    local transformationMaid = Maid.new()
    unit.KiteTransformationMaid = transformationMaid
    maid:Add(transformationMaid)

    maid:Add(task.defer(function()
        local function rollWeapon()
            local weaponList = table.clone(unit.WeaponList)
            if rollCount < rollsToUnlockMace then
                local index = table.find(weaponList, "Mace")
                if index then
                    table.remove(weaponList, index)
                end
            end

            if #weaponList == 0 then
                return
            end
            local randomIndex = math.random(1, #weaponList)
            local rolledWeapon = weaponList[randomIndex]

            newTimer:ResetStartTime()
            transformationMaid:Destroy()
            unit:GetSignal("RollWeapon"):Fire(rolledWeapon)
            rollCount += 1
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
