local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
Scorching Inferno: Charges a sphere of fire for {1}s. During the charge:

- $Burn on enemies in this unit's range deals {2}% more damage

On release:

- Apply a {3}% damage $Burn over {4}s to all enemies in range
- Enemies take {5}% more damage from $FireElement units while that $Burn lasts

Both increases belong to the enemy: several of this unit charging at once, or several of
these burns on one enemy, give each increase once. The two stack with each other. The
$Burn ticks once a second and $AcePassive1 adds to {3}
]]

-- // Damage taken increases One BeforeDamageTaken hook per enemy and pool, applying the
-- highest increase among its sources
type Pool = { [any]: { Maid: Maid.Class, Sources: { [{}]: (damageInfo: any) -> number } } }

local chargePool: Pool = setmetatable({}, { __mode = "k" }) :: any
local burnPool: Pool = setmetatable({}, { __mode = "k" }) :: any

-- Returns a function that removes the source. The hook goes with the enemy's last source
local function addIncrease(pool: Pool, enemy, getIncrease: (damageInfo: any) -> number): () -> ()
    local amplifier = pool[enemy]
    if not amplifier then
        amplifier = { Maid = Maid.new(), Sources = {} }
        pool[enemy] = amplifier

        local sources = amplifier.Sources
        amplifier.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end

            local highestIncrease = 0
            for _, getSourceIncrease in sources do
                highestIncrease = math.max(highestIncrease, getSourceIncrease(damageInfo))
            end
            damageInfo.Damage += damageInfo.Damage * highestIncrease
        end))
    end

    local sourceKey = {}
    amplifier.Sources[sourceKey] = getIncrease

    return function()
        amplifier.Sources[sourceKey] = nil
        if next(amplifier.Sources) then
            return
        end

        if pool[enemy] == amplifier then
            pool[enemy] = nil
        end
        amplifier.Maid:Destroy()
    end
end

local Ability = {}

function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return #unit:GetEnemiesInRange() > 0
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, _cooldown: CooldownClass.Class)
    local parameters = parameters or {}
    local gameClass = unit.GameClass

    local chargeTime = parameters[1] or 5
    local chargeBurnIncrease = parameters[2] and parameters[2] / 100 or 1
    local burnScaling = parameters[3] and parameters[3] / 100 or 5
    local burnDuration = parameters[4] or 12
    local flameDamageIncrease = parameters[5] and parameters[5] / 100 or 0.5

    local function getChargeIncrease(damageInfo): number
        if damageInfo.AttackType ~= "StatusEffect" then
            return 0
        end

        local effectName = damageInfo.DamageType
        if effectName ~= "Fire" and not Information.StatusEffects:HasTag(effectName, "Burn") then
            return 0
        end
        return chargeBurnIncrease
    end

    local function getFlameIncrease(damageInfo): number
        local sourceUnit = damageInfo.Unit :: UnitClass.Class?
        if PassiveUtils:IsValidUnit(sourceUnit) and sourceUnit:GetElement() == "Flame" then
            return flameDamageIncrease
        end
        return 0
    end

    -- No basic attacks while charging. Stopped before the cast, since StopAttack also
    -- stops VFX
    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    local chargeMaid = Maid.new()
    local chargeOver = false
    local function finishCharge()
        if chargeOver then
            return
        end
        chargeOver = true
        chargeMaid:Destroy()
        if next(unit) then
            unit:ResumeAttackLoop()
        end
    end
    -- Cut mid-charge (e.g. abilities disabled): the sphere never releases, so its VFX
    -- stops with it
    abilityMaid:Add(function()
        if not chargeOver and next(unit) and not unit.IsDestroying then
            unit:StopVFX(script.Name)
        end
        finishCharge()
    end)

    -- Follows his range for the charge, so enemies walking in or out gain or lose the
    -- increase
    local zone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    chargeMaid:Add(zone)

    local function amplifyBurns(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) or chargeMaid[enemy] then
            return
        end
        chargeMaid[enemy] = addIncrease(chargePool, enemy, getChargeIncrease)
    end

    chargeMaid:Add(zone.Entered:Connect(amplifyBurns))
    chargeMaid:Add(zone.Exited:Connect(function(enemy)
        chargeMaid[enemy] = nil
    end))
    for _, enemy in gameClass.Enemies do
        if PassiveUtils:IsValidEnemy(enemy) and zone:IsInRange(enemy) then
            amplifyBurns(enemy)
        end
    end

    unit:CastVFX({
        SkillName = script.Name,
        Persistent = true,
        Duration = chargeTime
    })

    abilityMaid:Add(unit.TimeManager:Delay(chargeTime, function()
        finishCharge()

        for _, enemy in unit:GetEnemiesInRange() do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            local burn = unit:ApplyStatusEffect(enemy, "Fire", {
                Scaling = burnScaling,
                Duration = burnDuration,
                Ticks = math.max(math.floor(burnDuration), 1),
                -- Its own lockout, so it lands beside a $Burn already on the enemy
                CooldownId = script.Name .. HttpService:GenerateGUID(false)
            })
            -- On the burn's own Maid: abilityMaid is replaced by the next cast, while the
            -- burn is still running
            if burn then
                burn.Maid:Add(addIncrease(burnPool, enemy, getFlameIncrease))
            end
        end
    end))
end

return Ability
