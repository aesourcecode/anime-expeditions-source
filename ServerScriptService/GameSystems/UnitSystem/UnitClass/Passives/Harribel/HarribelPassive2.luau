local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When $HarribelPassive1 or $HarribelAbility1 despawn:
- Summon $HarribelVaporCloud at that location for {1} seconds

While an enemy is inside of $HarribelVaporCloud:
- Apply $Burn
- Deal {2}% of this unit's current damage every {3} seconds
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local duration = parameters[1] or 5
    local damageMulti = parameters[2] and parameters[2] / 100 or 0.1
    local damageInterval = parameters[3] or 1

    maid:Add(unit:GetSignal("CreateVaporCloud"):Connect(function(cframe: CFrame)
        local resetMaid = Maid.new()
        maid:Add(resetMaid)

        local newZone = PassiveUtils:CreateZone(unit, {
            Name = "Vapor Cloud",
            CFrame = cframe or unit:GetCFrame(),
            Size = 6.5,
            ConstantSize = true,
            Color = Color3.new(0, 0.411765, 0.952941)
        })
        resetMaid:Add(newZone)

        resetMaid:Add(newZone.Entered:Connect(function(enemy)
            unit:ApplyStatusEffect(enemy, "Fire", { CooldownId = tostring(newZone.Replica.Id) })
        end))

        resetMaid:Add(PassiveUtils:ZoneTickDamage(unit, newZone, {
            Interval = damageInterval,
            DamageMulti = damageMulti
        }))

        resetMaid:Add(unit.MatchTimeManager:Delay(duration, function()
            resetMaid:Destroy()
        end))
    end))
end
