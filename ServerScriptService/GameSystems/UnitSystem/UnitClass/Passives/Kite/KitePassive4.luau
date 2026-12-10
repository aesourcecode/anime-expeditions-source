local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When swapped to:
- Spawn a clone of this unit for {1} seconds
- The clone will roll between Scythe and Rifle
- Instantly roll again Roll 3 has a {2} second cooldown
]]

-- Mace
return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local cloneDuration = parameters[1] or 5
    local maceCooldown = parameters[2] or 5

    maid:Add(unit:GetSignal("RollWeapon"):Connect(function(rolledWeapon)
        if rolledWeapon ~= "Mace" then
            return
        end

        unit:StopAttack()
        unit:CastVFX({ SkillName = "Skill7" })
        unit:SetIdleAnimation("Idle")

        local clone = PassiveUtils:SpawnClone(unit, {
            UnitName = unit:GetUnitName(),
            Offset = CFrame.new(2, 0, 0),
            Upgrade = unit:GetUpgrade(),
            Unsellable = true,
            Unupgradeable = true,
            PassivesDisabled = true,
            AbilitiesDisabled = true,
            AccessoryDisabled = true
        })

        clone:AddPassive("KitePassive1Clone", true)
        clone:AddPassive("KitePassive2", true)
        clone:AddPassive("KitePassive3", true)
        maid.MaceClone = clone :: {}

        local connection = unit.Upgraded:Connect(function()
            local upgrade = unit:GetUpgrade()
            clone:SetUpgrade(upgrade)
        end)

        maid:Add(connection)
        clone.Maid:Add(connection)

        maid.MaceCloneDelay = unit.TimeManager:delay(cloneDuration, function()
            maid.MaceClone = nil
        end)

        local index = table.find(unit.WeaponList, "Mace")
        if index then
            table.remove(unit.WeaponList, index)
        end

        maid.MaceCooldown = unit.TimeManager:delay(maceCooldown, function()
            if not table.find(unit.WeaponList, "Mace") then
                table.insert(unit.WeaponList, "Mace")
            end
        end)

        unit:GetSignal("RerollWeapon"):Fire()
    end))
end
