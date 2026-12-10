local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When $ChosoExplode activates:
    - Leave a $ChosoBloodPool on the ground for {1} seconds (Capacity: {2})
    - Enemies walking on $ChosoBloodPool will take {3}% of Blood's current damage every {4} seconds
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass
    -- Pools sit in the world and their DespawnTime is extended by other units, so all on
    -- match time
    local matchTimeManager = unit.MatchTimeManager

    local activeZones = {}
    local duration = parameters[1] or 1
    local capacity = parameters[2] or 2
    local damageMulti = parameters[3] and parameters[3] / 100 or 0.1
    local interval = parameters[4] or 1

    maid:Add(unit:GetSignal("CreateBloodPool"):Connect(function(poolCFrame)
        if #activeZones >= capacity then
            return
        end

        local unitCFrame = unit:GetCFrame()
        local offset = unitCFrame:PointToObjectSpace(poolCFrame.Position)

        local newZone = PassiveUtils:CreateZone(unit, {
            Name = "BloodPool",
            Hidden = false,
            ConstantSize = true,

            CFrameOffset = CFrame.new(offset),
            Size = 5,
            Color = Color3.new(0.580392, 0, 0.00784314)
        })
        table.insert(activeZones, newZone)

        local poolMaid = Maid.new()
        maid:Add(poolMaid)
        poolMaid:Add(function()
            PassiveUtils:RemoveFromArray(activeZones, newZone)
            newZone:Destroy()
        end)

        -- Also a Bleed $PathTrap (see PassiveUtils:AddPathTrap), which $AlucardPassive2
        -- takes over and enhances. Taken over, its damage goes out under that unit, still
        -- from this unit's damage
        local trap: PassiveUtils.PathTrap = {
            Owner = unit,
            Source = unit,
            Zone = newZone,
            StatusEffect = "Bleed",
            DamageMultiplier = 1,
            DespawnTime = matchTimeManager.Time + duration
        }
        PassiveUtils:AddPathTrap(gameClass, trap, poolMaid)

        poolMaid:Add(PassiveUtils:RunInterval(unit, interval, function()
            local source = PassiveUtils:GetPathTrapSource(trap)
            local damage = unit:GetDamage() * damageMulti * trap.DamageMultiplier

            for _, enemy in table.clone(newZone.Inside) do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end
                source:DamageEnemy(enemy, { Damage = damage, AttackType = "Zone" })
            end
        end, matchTimeManager))

        -- Checked rather than delayed, so a takeover's extra duration counts
        poolMaid:Add(PassiveUtils:RunInterval(unit, 0.25, function()
            if matchTimeManager.Time < trap.DespawnTime then
                return
            end
            poolMaid:Destroy()
        end, matchTimeManager))
    end))

    maid:Add(function()
        table.clear(activeZones)
    end)
end
