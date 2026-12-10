local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Upgrade {1}:
    - Summon a $WolfSpirit at this unit's position
    - $WolfSpirit will have {2}% of this unit's damage as its base damage, and can be upgraded independently
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    -- print(`[MegumiPassive2] passive added for {unit:GetUnitName()} at upgrade {unit:GetUpgrade()}`)

    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local upgradeRequired = parameters[1] or 1
    local damagaDerivation = parameters[2] and parameters[2] / 100 or 0.5
    local wolf = nil

    local function spawnWolf()
        if wolf then
            return
        end
        if unit:GetUpgrade() < upgradeRequired then
            return
        end

        local cloneParams: PassiveUtils.CloneParams = {
            UnitName = "MegumiWolf",
            Offset = CFrame.new(3, 1.2, 0),
            Unsellable = true,

            Upgrade = unit:GetAttribute("WolfUpgrade") or 0,
            SkinDisabled = true,
            PassivesDisabled = true,
            AbilitiesDisabled = true,
            AccessoryDisabled = true,
            MoveSpeedMultiplier = 1000
        }
        wolf = PassiveUtils:SpawnClone(unit, cloneParams)
        maid:Add(wolf)

        -- Track upgrade
        maid:Add(function()
            unit:SetAttribute("WolfUpgrade", nil)
        end)

        wolf.Upgraded:Connect(function(newUpgrade)
            unit:SetAttribute("WolfUpgrade", newUpgrade)
        end)
        local gamePlayer = unit.GamePlayerClass
        local autoUpgradePriority = gamePlayer:GetAutoUpgradePriority(unit.ID)
        if autoUpgradePriority and wolf:IsUpgradeable() then
            gamePlayer:ChangeUnitAutoUpgradePriority(wolf.ID, autoUpgradePriority)
        end
    end

    spawnWolf()
    maid:Add(unit.Upgraded:Connect(function()
        spawnWolf()
    end))
end
