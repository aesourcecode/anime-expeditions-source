local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
Every {1} $RegularAttacks:

- Create a $Distortion on this unit's $Target for {2} seconds

Enemies walking into $Distortion will:

- Disappear from the map for {3} seconds ({5}s Cooldown)
- Take {4}% of this unit's current damage

Enemies will not move while in $Distortion.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local attacksToActivate = math.max(parameters[1] or 1, 1)
    local distortionDuration = parameters[2] or 5
    local distortedDuration = parameters[3] or 1
    local damageMulti = parameters[4] and parameters[4] / 100 or 1
    local gameClass = unit.GameClass

    local counter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attacksToActivate,
        FillGradient = "BrightPurple",
        Passive = parameters.Passive
    })
    maid:Add(counter)

    local function createDistortion(cframe: CFrame)
        local distortionMaid = Maid.new()
        local hitEnemies = {}
        local maidTaskId = maid:Add(distortionMaid)

        local zone = ZoneClass.New({
            Owner = unit,
            Name = "Distortion",
            CFrame = cframe,
            Size = 10,
            Color = Color3.fromRGB(73, 39, 120)
        })
        zone:ConnectTargets(gameClass)
        distortionMaid:Add(zone)

        local function distort(enemy: UnitClass.Enemy)
            if hitEnemies[enemy] then
                return
            end
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end
            hitEnemies[enemy] = true

            unit:DamageEnemy(enemy, {
                Damage = unit:GetDamage() * damageMulti * (unit.DistortionDamageMult or 1),
                AttackType = "Extra",
                SkillName = script.Name
            })

            unit:ApplyStatusEffect(enemy, "Distorted", {
                Duration = distortedDuration,
                CooldownId = tostring(zone.Replica.Id)
            })

            if PassiveUtils:IsValidEnemy(enemy) and enemy:GetHealth() > 0 then
                unit:GetSignal("GriffithFemtoDistortionSurvived"):Fire(enemy)
            end
        end

        distortionMaid:Add(zone.Entered:Connect(distort))

        distortionMaid:Add(unit.MatchTimeManager:Delay(distortionDuration, function()
            distortionMaid:Destroy()
        end))
        distortionMaid:Add(function()
            table.clear(hitEnemies)
        end)
        distortionMaid:Add(function()
            maid[maidTaskId] = nil
        end)
    end

    maid:Add(unit.AttackStarted:Connect(function(_attackName, attackType, attackInfo)
        if attackType ~= "Default" then
            return
        end

        counter:Add(1)
        if not counter:IsMaxed() then
            return
        end

        counter:Empty()
        local attackInfo = attackInfo or {}
        createDistortion(attackInfo.TargetCFrame or unit:GetCFrame())
    end))
end
