local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local defaultParameters = {
    SelectedOnPlacement = false
}

local TurretUnitClass = {}
TurretUnitClass.__index = TurretUnitClass

type TurretUnitClass = typeof(setmetatable({} :: {}, TurretUnitClass))
export type Class = TurretUnitClass & UnitClass.Class
export type Parameters = UnitClass.Parameters

function TurretUnitClass.new(params: UnitClass.Parameters?): Class
    local params: UnitClass.Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self = setmetatable(UnitClass.new(params) :: any, TurretUnitClass) :: Class
    setmetatable(TurretUnitClass, UnitClass)

    local owner = self:GetOwner()

    -- yen on hit

    local lastYenAttackId

    self.Maid:GiveTask(self:BeforeDamageDealt(function(dmgInfo)
        if not self.GameClass or not self.GameClass.GameUpgrades then
            return
        end

        local yenOnHit = self.GameClass.GameUpgrades:GetCalculatedStat("YenOnHit", nil, owner)
        if yenOnHit <= 0 then
            return
        end

        if dmgInfo.AttackId == lastYenAttackId then
            return
        end
        lastYenAttackId = dmgInfo.AttackId

        local gamePlayer = owner and self.GameClass:GetGamePlayer(owner)
        if not gamePlayer then
            return
        end

        gamePlayer:AddYen(yenOnHit)
    end))

    -- bounty mark

    local bountyMarkThreshold = 0
    local bountyAttackCount = 0
    local lastAttackId

    self.Maid:GiveTask(self:BeforeDamageDealt(function(damageInfo)
        if not self.GameClass or not self.GameClass.GameUpgrades then
            return
        end
        bountyMarkThreshold = self.GameClass.GameUpgrades:GetCalculatedStat("BountyMark", nil, owner)
        if bountyMarkThreshold <= 0 then
            return
        end

        if damageInfo.AttackId ~= lastAttackId then
            lastAttackId = damageInfo.AttackId
            bountyAttackCount += 1
        end

        if bountyAttackCount % bountyMarkThreshold == 0 then
            local enemy = damageInfo.Enemy
            if enemy and next(enemy) and enemy.Alive then
                self:ApplyStatusEffect(enemy, "BountyMark", {
                    Duration = 999_999,
                    IgnoreCooldown = true
                })
            end
        end
    end))

    return self
end

function TurretUnitClass.GetUnitName(self: Class): string
    return "ExpeditionTurret"
end

-- function TurretUnitClass.CastVFX(self: Class, info: any) local upgradeInfo =
-- self:GetUpgradeStats() Nodes.PLAY_SKILL_VFX:FireAllClients({ VFXName = info.VFXName or
-- self:GetUnitName(), SkillName = info.SkillName or upgradeInfo.SkillName, UnitCFrame =
-- info.UnitAttackCFrame or self:GetCFrame(), TargetCFrame = info.TargetCFrame or
-- self:GetCFrame(), Model = self.Parameters.Model, }) end

function TurretUnitClass.UpdateBaseStats(self: Class, upgrade: number?)
    self.BaseStats = self:GetUpgradeStats(upgrade or 0)
end

function TurretUnitClass.GetUnitInfo(self: Class)
    return {
        UpgradeInfo = {
            [0] = {
                Cost = 0,
                Damage = 100,
                Range = 30,
                SPA = 2,
                HitboxType = "Single",
                HitboxSize = 30,
                SkillName = "Skill1",
                Passives = { "TurretPassive1" },
                Abilities = {}
            }
        }
    }
end

-- function TurretUnitClass.GetSkillDelays(self: Class) return { AttackSpeed = 1,
-- DelayBeforeAttack = 0, DelayAferAttack = 0, DelayBetweenTicks = 0.1, Ticks = 1,
-- TotalTickDelay = 0.1, TotalTime = 0.1, } end

function TurretUnitClass.GetStatParameters(self: Class)
    return {
        Level = 1,
        Trait = nil,
        Ascension = nil,
        StatPotential = nil,
        Equipment = {},
        Buffs = self:GetReceivedBuffData(),
        GameModifiers = self.GameClass.GameModifiers:GetAll()
    }
end

function TurretUnitClass.SetTypes(self: Class) end

function TurretUnitClass.UpdateEquipmentData(self: Class)
    self:SetEquipmentData({})
end

function TurretUnitClass.IsSupport(self: Class): boolean
    return false
end

function TurretUnitClass.IsFarm(self: Class): boolean
    return false
end

function TurretUnitClass.GetUpgradeStats(self: Class, upgrade: number?)
    local statIncrease = 0
    if self.GameClass then
        local hostPlayerClass = self.GameClass:GetHostPlayerClass()
        if hostPlayerClass then
            local increase = self.GameClass:GetExpeditionUpgradeModifier(
                hostPlayerClass,
                { "TurretStatIncrease" },
                true
            ) or 0
            if increase and increase > 0 then
                statIncrease += increase
            end
        end
    end

    local multi = 1 + (statIncrease / 100)

    local overridedBase = self:GetOverridedBaseStats()
    return TableUtils.Merge({
        Cost = 0,
        Damage = math.round(100 * multi),
        Range = math.round(30 * multi),
        SPA = math.max(2 / multi, 0.5),
        HitboxType = "Single",
        HitboxSize = math.round(30 * multi),
        SkillName = "Skill1",
        CritChance = 0,
        CritDamage = 50,
        Passives = { "TurretPassive1" },
        Abilities = {},
        Unsellable = true,
        Unupgradeable = true
    }, overridedBase)
end

return TurretUnitClass
