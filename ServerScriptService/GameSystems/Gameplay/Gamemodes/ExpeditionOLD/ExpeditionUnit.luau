local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local defaultParameters = {}

local ExpeditionUnit = {}
ExpeditionUnit.__index = ExpeditionUnit

type ExpeditionUnit = typeof(setmetatable({} :: {}, ExpeditionUnit))
export type Class = ExpeditionUnit & UnitClass.Class
export type Parameters = UnitClass.Parameters

function ExpeditionUnit.new(params: UnitClass.Parameters?): Class
    local params: UnitClass.Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self = setmetatable(UnitClass.new(params) :: any, ExpeditionUnit) :: Class
    setmetatable(ExpeditionUnit, UnitClass)
    return self
end

function ExpeditionUnit.Initialize(self: Class)
    UnitClass.Initialize(self)

    local owner = self:GetOwner()

    -- yen on hit

    local lastYenAttackId

    self.Maid:GiveTask(self:BeforeDamageDealt(function(damageInfo)
        if not self.GameClass or not self.GameClass.GameUpgrades then
            return
        end

        local yenOnHit = self.GameClass.GameUpgrades:GetCalculatedStat("YenOnHit", nil, owner)
        if yenOnHit <= 0 then
            return
        end

        if damageInfo.AttackId == lastYenAttackId then
            return
        end
        lastYenAttackId = damageInfo.AttackId

        local gamePlayer = owner and self.GameClass:GetGamePlayer(owner)
        if not gamePlayer then
            return
        end

        gamePlayer:AddYen(yenOnHit)
    end))

    -- bounty mark

    local hitData = {}
    local bountyAttackCount = 0
    local bountyMarkThreshold = 0

    self.Maid:GiveTask(self:BeforeDamageDealt(function(damageInfo)
        if not self.GameClass or not self.GameClass.GameUpgrades then
            return
        end
        bountyMarkThreshold = self.GameClass.GameUpgrades:GetCalculatedStat("BountyMark", nil, owner)
        if bountyMarkThreshold <= 0 then
            return
        end

        local attackId = damageInfo.AttackId or tostring(Random.new(1, 1e9))
        if not hitData[attackId] then
            hitData[attackId] = {}
            bountyAttackCount += 1
        end

        if hitData[attackId][damageInfo.Enemy] then
            return
        end

        if bountyAttackCount > 0 and bountyAttackCount % bountyMarkThreshold == 0 then
            if damageInfo.Enemy and next(damageInfo.Enemy) and damageInfo.Enemy.Alive then
                self:ApplyStatusEffect(damageInfo.Enemy, "BountyMark", {
                    Duration = 999_999,
                    IgnoreCooldown = true
                })
            end
        end

        hitData[attackId][damageInfo.Enemy] = true
        self.Maid[attackId] = self.TimeManager:Delay(5, function()
            table.clear(hitData[attackId])
        end)
    end))
end

-- Overide UnitClass.Clone
function ExpeditionUnit.Clone(self, params)
    local clone = UnitClass.Clone(self, params)
    setmetatable(clone, getmetatable(self))
    return clone
end

-- Override UnitClass.GetUpgradeStats to add stat upgrades to base stats
function ExpeditionUnit.GetUpgradeStats(self: Class, upgrade: number): Types.UpgradeStats
    local upgradeStats = UnitClass.GetUpgradeStats(self, upgrade)

    local generalUnitDamage = self.GameClass:GetExpeditionUpgradeModifier(self.PlayerClass, { "GeneralUnitDamage" })
        or 0
    local farmYenBonus = self.GameClass:GetExpeditionUpgradeModifier(self.PlayerClass, { "FarmYenBonus" }) or 0
    local damageBuff = 1 + (generalUnitDamage / 100)
    local farmBuff = (1 + (farmYenBonus / 100))

    upgradeStats.Damage = math.floor((upgradeStats.Damage or 0) * damageBuff)
    upgradeStats.Farm = math.floor((upgradeStats.Farm or 0) * farmBuff)
    return upgradeStats
end

-- Override GetUnitData to not use playerclass unless needed. because of setting traits &
-- removing traits within gamemode.
function ExpeditionUnit.GetUnitData(self: Class): Types.UnitData?
    local unitId = self:GetUnitID()
    local unitData = self.Replica.Data.UnitData

    if self.PlayerClass and (not unitData or not next(unitData)) then
        local playerUnitData = self.PlayerClass:GetUnitData(unitId)
        unitData = playerUnitData or unitData
    end

    local cloneUnitData = table.clone(unitData)
    if not table.isfrozen(cloneUnitData) then
        table.freeze(cloneUnitData)
    end

    return cloneUnitData
end
function ExpeditionUnit.GetSellValue(self: Class): number
    local sellValueDamageBased = self.GameClass:GetExpeditionUpgradeModifier(self.PlayerClass, {
        "SellValueDamageBased"
    }) or 0
    if sellValueDamageBased > 0 then
        local totalDamage = self:GetTotalDamage()
        return math.clamp(totalDamage, 0, 10000)
    end
    return self.Replica.Data.SellValue or 0
end

function ExpeditionUnit.ApplyBuff(self: Class, target, buffParams: BuffClass.Parameters): BuffClass.Class
    local gameUpgrades = self.GameClass.GameUpgrades
    local stat = buffParams.Stat
    local value = buffParams.Value or 0

    local newBuff: BuffClass.Class = UnitClass.ApplyBuff(self, target, buffParams)

    if not buffParams.HideValueChanges then
        local function applyBonusBuff(stat, value, buffType, sourceText, metaKey)
            if value <= 0 then
                return
            end

            -- Destroy any previous bonus buff we own for this stat, so repeated ApplyBuff
            -- calls from this source don't accumulate undestroyed buffs
            local existing = target:GetMetaValue(metaKey)
            if existing then
                target:SetMetaValue(metaKey, nil)
                existing:Destroy()
            end

            if value <= 0 then
                return
            end

            local bonusBuff = BuffClass.new({
                Stat = stat,
                Value = value,
                Type = buffType,
                Duration = buffParams.Duration,
                TimeManager = self.GameClass.TimeManager,
                SourceText = sourceText,
                StackId = metaKey
            })
            bonusBuff:Apply(target)
            target:SetMetaValue(metaKey, bonusBuff)

            -- Clean up if the buff we rode in on gets destroyed first
            newBuff.Destroying:Once(function()
                if target:GetMetaValue(metaKey) == bonusBuff then
                    target:SetMetaValue(metaKey, nil)
                    bonusBuff:Destroy()
                end
            end)
        end

        local function refreshBonusBuffs()
            applyBonusBuff(
                "Damage",
                gameUpgrades:GetCalculatedStat("BuffBonusDamage") / 100,
                "Multiply",
                "Buff Strength",
                self.ID .. "_BuffBonusDamage"
            )
            applyBonusBuff(
                "Range",
                gameUpgrades:GetCalculatedStat("BuffBonusRange") / 100,
                "Multiply",
                "Extended Reach",
                self.ID .. "_BuffBonusRange"
            )
            applyBonusBuff(
                "CritChance",
                gameUpgrades:GetCalculatedStat("BuffBonusCritChance"),
                "Add",
                "Razor Focus",
                self.ID .. "_BuffBonusCritChance"
            )
        end

        refreshBonusBuffs()
        newBuff.Maid:GiveTask(gameUpgrades.CardApplied:Connect(function(cardKey)
            if cardKey == "Buff1" or cardKey == "Buff2" or cardKey == "Buff3" then
                refreshBonusBuffs()
            end
        end))
    end

    return newBuff
end

return ExpeditionUnit
