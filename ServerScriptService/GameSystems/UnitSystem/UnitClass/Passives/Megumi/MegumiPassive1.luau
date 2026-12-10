local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Upgrade {1}:
    - Summon a $WingedSpirit at this unit's position that will circle at {2}% of this unit's range
    - $WingedSpirit will deal {3}% of this unit's current damage every {4} seconds in its current location and apply $Stun
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local upgradeRequired = parameters[1] or 1

    local rangeDerivation = parameters[2] and parameters[2] / 100 or 1
    local damagaDerivation = parameters[3] and parameters[3] / 100 or 0.5

    local interval = parameters[4] or 10
    local nueClone: UnitClass.Class = nil

    local function spawnNue()
        if nueClone then
            return
        end
        if unit:GetUpgrade() < upgradeRequired then
            return
        end
        local startUpgrade = unit:GetAttribute("NueUpgrade") or 0

        -- Spawn Nue
        local cloneParams: PassiveUtils.CloneParams = {
            UnitName = "MegumiNue",
            Offset = CFrame.new(-3, 0, 0),
            DynamicFollowOffset = gameClass:GetGamemode() == "Expedition",
            BaseStatDerivations = { Damage = damagaDerivation, Range = rangeDerivation },

            Upgrade = unit:GetAttribute("NueUpgrade") or 0,
            MaxUpgrade = 0,
            Unsellable = true,
            Unupgradeable = true,
            SkinDisabled = true,
            PassivesDisabled = true,
            AccessoryDisabled = true
        }
        nueClone = PassiveUtils:SpawnClone(unit, cloneParams)
        nueClone:SetOverridedStats({ SPA = interval, Abilities = {} })
        nueClone:SetAttribute("StatusEffectImmune", true)
        nueClone:AddAbility("NueAbility1")
        maid:Add(nueClone)

        -- Track upgrade
        maid:Add(function()
            unit:SetAttribute("NueUpgrade", nil)
        end)

        nueClone.Upgraded:Connect(function(newUpgrade)
            unit:SetAttribute("NueUpgrade", newUpgrade)
        end)
    end

    spawnNue()
    maid:Add(unit.Upgraded:Connect(function()
        spawnNue()
    end))
end
