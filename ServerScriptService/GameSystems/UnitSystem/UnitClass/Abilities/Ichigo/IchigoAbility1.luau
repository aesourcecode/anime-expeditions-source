local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Soul Reaper can relocate to anywhere within his range, leaving a mirage clone in his
original location at {1}% of current damage. The oldest mirage will disappear when a new
mirage is formed. (Capacity {2}).
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 1
    local capacity = parameters[2] or 1
    local isAuto = parameters.AutoUsed

    local originalCFrame = unit:GetCFrame()
    local useCount = unit:GetAttribute("MirageStepUses") or 0
    local offset = useCount % 2 == 0 and CFrame.new(0, 0, 2) or CFrame.new(0, 0, -2)
    local forcedCFrame = originalCFrame * offset

    local gameParams = unit.GameClass and unit.GameClass:GetParameters() or {}
    local gamemode = gameParams.Gamemode

    local newCFrame = isAuto and forcedCFrame
        or AbilityUtils:UnitPlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            Maid = abilityMaid
        })
    if not newCFrame then
        return "Unable to teleport to this location!"
    end

    local teleported = unit:SetCFrame(newCFrame, isAuto)
    if not teleported then
        return "Unable to teleport to this location!"
    end

    -- Create clone
    local newClone = unit:Clone({
        Upgrade = unit:GetUpgrade(),
        Unsellable = true,
        Unupgradeable = true,
        SelectedOnPlacement = false,
        AbilitiesDisabled = true,

        BaseStatDerivations = {
            Damage = damageMulti
        }
    })

    newClone.IsMirage = true
    newClone:SetCFrame(originalCFrame, true)
    abilityMaid.Mirage = newClone :: {}
    unit:SetAttribute("MirageStepUses", useCount + 1)

    -- Overwrite stats
    newClone:AddModelEffect("Mirage")

    unit.GamePlayerClass:AddGameUnit(newClone, {
        Init = true,
        IgnorePlacementCount = true
    })

    local connection = unit.Upgraded:Connect(function(upgrade)
        newClone:SetUpgrade(upgrade)
        newClone:SetOverridedBaseStats({
            Damage = unit:GetBaseStat("Damage") * damageMulti,
            Range = unit:GetBaseStat("Range"),
            SPA = unit:GetBaseStat("SPA")
        })
    end)
    newClone.Maid:Add(connection)

    abilityMaid.AbilityRemoved = unit.AbilityRemoved:Once(function()
        abilityMaid.Mirage = nil
    end)
end

return Ability
