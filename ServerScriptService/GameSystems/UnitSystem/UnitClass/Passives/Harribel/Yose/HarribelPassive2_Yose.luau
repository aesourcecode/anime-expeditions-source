local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
    Boiling Waters - Passive 2

    When the water wave disappears at the start of this unit's range:
    - A vapor cloud appears for {1} seconds

    Vapor cloud:
    - Applies $Burn when touched
    - Deals {2}% of this unit's current damage every second
]]

local function getHitboxSize(unit: UnitClass.Class): number
    local hitboxSize = unit:GetStat("HitboxSize")

    if typeof(hitboxSize) == "number" and hitboxSize > 0 then
        return hitboxSize
    end

    if typeof(hitboxSize) == "Vector3" then
        return math.max(hitboxSize.X, hitboxSize.Z) / 2
    end

    return 10
end

local function damageEnemy(unit: UnitClass.Class, enemy: UnitClass.Enemy, damage: number)
    if not PassiveUtils:IsValidEnemy(enemy) then
        return
    end

    unit:DamageEnemy(enemy, {
        Damage = damage,
        AttackType = "Zone",
        SkillName = "BoilingWaters"
    })
end

local function spawnVaporCloud(
    unit: UnitClass.Class,
    cloudCFrame: CFrame,
    duration: number,
    damageMulti: number,
    maid: Maid.Class
)
    local hitboxSize = getHitboxSize(unit)
    if hitboxSize <= 0 then
        return
    end

    local cloudMaid = Maid.new()
    maid:Add(cloudMaid)

    local zone = ZoneClass.New({
        Owner = unit,
        CFrame = cloudCFrame,
        Size = hitboxSize,
        Name = "HarribelVaporCloud",
        Hidden = true
    })
    zone:ConnectTargets(unit.GameClass)
    cloudMaid:Add(zone)

    cloudMaid:Add(zone.Entered:Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        unit:ApplyStatusEffect(enemy, "Fire", {})
    end))

    cloudMaid:Add(PassiveUtils:RunInterval(unit, 1, function()
        local damage = unit:GetDamage() * damageMulti

        for _, enemy in zone.Inside do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:ApplyStatusEffect(enemy, "Fire", {})
            damageEnemy(unit, enemy, damage)
        end
    end, unit.MatchTimeManager))

    cloudMaid:Add(unit.MatchTimeManager:Delay(duration, function()
        cloudMaid:Destroy()
    end))
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local cloudDuration = math.max(tonumber(parameters[1]) or 5, 0.1)
    local cloudDamageMulti = (tonumber(parameters[2]) or 100) / 100

    maid:Add(unit:GetSignal("HarribelWaterWaveEnded"):Connect(function(cloudCFrame: CFrame)
        spawnVaporCloud(unit, cloudCFrame, cloudDuration, cloudDamageMulti, maid)
    end))
end
