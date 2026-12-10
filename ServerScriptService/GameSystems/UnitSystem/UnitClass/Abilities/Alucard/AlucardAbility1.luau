local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AlucardKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Alucard.AlucardKit)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
Total Release: Level Zero: You are the Commander.

On activation:
- Speak the command: Search and Destroy
- Opens this unit's Cadaver Domain for {1}s
- Performs $AlucardEVO_Skill3 for {2}% damage

Cadaver Domain: All enemies on the map are afflicted with $Burdened for the duration of
the ability
- $Burdened immobilizes enemies and bypasses all lockouts without applying a lockout of
  its own Uses: 1

Restraint lvl 0 (AlucardKit.Skills.RestraintLevelZero) is queued as its own skill, so it
plays the AlucardAbility1 VFX rather than attack 3's (its timings are in
AssetInfo/Units/Alucard). In Anti-Freak "Obliteration", $AlucardPassive1's extra damage
adds to Restraint lvl 0's multiplier (300% + 100% = 400%). "All enemies on the map" is
this player's map only: the Testing Zone shares one game between players, whose enemies
are told apart by GameID / MapID.
]]

local Ability = {}

-- Only this unit's map (see above)
local function isOwnMapEnemy(unit: UnitClass.Class, enemy: UnitClass.Enemy): boolean
    local gameId = unit:GetGameID()
    local mapId = unit:GetMapID()
    if gameId and enemy:GetGameID() ~= gameId then
        return false
    end
    if mapId and enemy:GetMapID() ~= mapId then
        return false
    end
    return true
end

-- Uses: 1, so auto-use waits for something to hold
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return next(EnemyClass.GetAll(unit:GetGameID(), unit:GetMapID())) ~= nil
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local domainDuration = parameters[1] or 10
    local attackDamage = parameters[2] and parameters[2] / 100 or 3
    local gameClass = unit.GameClass
    -- The domain holds enemies, so its end time, remaining Duration and end Delay share
    -- the match clock
    local timeManager = unit.MatchTimeManager

    -- On the unit, not abilityMaid: disabling abilities mid-domain mustn't free every
    -- enemy early. Selling Alucard ends it
    local domainMaid = Maid.new()
    unit.Maid.AlucardCadaverDomain = domainMaid

    -- Burdened lasts until the domain ends, including for enemies that spawn while it's
    -- open
    local endTime = timeManager.Time + domainDuration
    local function burden(enemy: UnitClass.Enemy)
        if not PassiveUtils:IsValidEnemy(enemy) or not enemy.Alive then
            return
        end
        if not isOwnMapEnemy(unit, enemy) then
            return
        end

        local remaining = endTime - timeManager.Time
        if remaining <= 0 then
            return
        end

        unit:ApplyStatusEffect(enemy, AlucardKit.Burdened, {
            Duration = remaining
        })
    end

    for _, enemy in EnemyClass.GetAll(unit:GetGameID(), unit:GetMapID()) do
        burden(enemy)
    end
    domainMaid:Add(gameClass.EnemyAdded:Connect(burden))

    timeManager:Delay(domainDuration, function()
        if not next(unit) or unit.IsDestroying then
            return
        end
        if unit.Maid.AlucardCadaverDomain == domainMaid then
            unit.Maid.AlucardCadaverDomain = nil
        end
    end)

    -- Restraint lvl 0, which plays the AlucardAbility1 VFX. Hits every enemy on this
    -- player's map (Global hitboxes only find enemies with this unit's GameID / MapID)
    unit:StopAttack()
    local queuedAttack = unit:QueueAttack(AlucardKit.Skills.RestraintLevelZero, {
        Damage = unit:GetDamage() * attackDamage,
        HitboxType = "Global",
        AttackType = "Nuke",
        IgnoreTarget = true
    }, -2)
    abilityMaid:Add(queuedAttack.Maid)
end

return Ability
