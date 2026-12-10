local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EnemyPassiveUtils = require(ServerScriptService.GameSystems.EnemySystem.EnemyPassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local ExpeditionDressrosaBoss = {}
ExpeditionDressrosaBoss.__index = ExpeditionDressrosaBoss

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        PillarCount: number,
        Maid: Maid.Class
    },
    ExpeditionDressrosaBoss
))

function ExpeditionDressrosaBoss.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties or {},

        PillarCount = 0,

        Maid = Maid.new()
    }, ExpeditionDressrosaBoss)

    return self
end

--[[
    Every X intervals, Doffy attaches his Strings onto X random Units on the Payload (excluding farms) for X amount of seconds.
    If String attached unit kills more than X enemies, they will get stunned for X seconds.

    Doffy grows 4 String pillars from the sides of the Payload, each slowing the Payload movement speed down by x%
    and making Doffy invincible until all pillars are destroyed.

    *IMPORTANT PLEASE READ; REGARDING PILLAR PRIORITY
      • keep pillars the same way it is rn, lowest priority and can only be focused by setting priority to closest
      • if least priority pillars only spawn towards the back of the tentacle so they are more likely to be hit by cone & line
      • pillars have most priority and units would shift focus to attack tentacles over enemies
      • incorporate player interaction, walk up and interact
      • pillars soak up damage taken by enemies and boss
]]

function ExpeditionDressrosaBoss.Initialize(self: Class)
    local owner = self.Owner
    local properties = self.Properties
    local gameClass = owner.GameClass
    local mapClass = owner.MapClass or gameClass.MapClass

    if not gameClass or not next(gameClass) or not gameClass:IsActive() then
        return
    end

    self.Maid:Add(function()
        if gameClass and next(gameClass) and gameClass:IsActive() then
            gameClass:RemovePayloadSpeedMultiplier("DoffyPillars")
            owner:MakeTargetable()
        end
    end)

    self.Maid:Add(task.spawn(function()
        local interval = properties.StringInterval
        while next(owner) and owner.Alive do
            owner.TimeManager:wait(interval)
            if not owner or not next(owner) or not owner.Alive then
                continue
            end
            self:TriggerStrings()
        end
    end))

    local isPillarTriggered = false
    local pillarThreshold = properties.Health_Trigger / 100
    self.Maid:Add(owner.HealthChanged:Connect(function(newHealth, oldHealth)
        if isPillarTriggered then
            return
        end
        if not next(owner) or not owner.Alive then
            return
        end
        if owner:GetRemainHealthPercent() > pillarThreshold then
            return
        end
        isPillarTriggered = true
        self:SpawnPillars()
    end))

    owner.Replica:Set({ "Thresholds" }, properties.Thresholds)
end

function ExpeditionDressrosaBoss.SpawnPillars(self: Class)
    local owner = self.Owner
    local properties = self.Properties
    local gameClass = owner.GameClass
    local mapClass = owner.MapClass or gameClass.MapClass

    local payload = mapClass:GetPayload()
    if not payload or not payload.PrimaryPart then
        warn("ExpeditionDressrosaBoss: Payload or PrimaryPart not found, skipping pillar spawn")
        return
    end

    local payloadCFrame = payload.PrimaryPart.CFrame
    local pillarCount = properties.PillarCount
    local pillarHealth = properties.PillarHealth

    local size = payload.PrimaryPart.Size
    local halfX = size.X / 2
    local halfZ = size.Z / 2
    local cornerOffsets = {
        Vector3.new(halfX, 0, halfZ),
        Vector3.new(-halfX, 0, halfZ),
        Vector3.new(halfX, 0, -halfZ),
        Vector3.new(-halfX, 0, -halfZ)
    }

    gameClass:SendGameWarning({
        Text = "Watch Out!",
        SubText = "Pillars have emerged! Destroy them to continue attacking String Demon!",
        Duration = 4,
        UseOsTime = true
    })

    for i = 1, pillarCount do
        local offset = cornerOffsets[i] or Vector3.zero
        local spawnCFrame = payloadCFrame + offset
        local pillar = gameClass:SpawnEnemy({
            Name = "String Pillar",
            ModelName = "ExpeditionStringPillar",
            Type = "Basic 1",
            Health = pillarHealth,
            MaxHealth = pillarHealth,
            Speed = 0,
            Scale = 1,
            ForcedCFrame = spawnCFrame,
            YenDropDisabled = true,
            Sandbox = true,
            BypassPause = true,

            BypassScaling = true,
            NoAttacking = true
        })

        if not pillar then
            continue
        end

        self.PillarCount += 1
        self:PillarCountChanged()

        local pillarMaid = Maid.new()
        self.Maid:Add(pillarMaid)

        pillarMaid:Add(pillar.Destroyed:Once(function()
            self.PillarCount -= 1
            self:PillarCountChanged()
            pillarMaid:Destroy()
        end))
    end
end

function ExpeditionDressrosaBoss.PillarCountChanged(self: Class)
    local owner = self.Owner
    local properties = self.Properties
    local gameClass = owner.GameClass

    if self.PillarCount > 0 then
        owner:MakeUntargetable()
    else
        owner:MakeTargetable()
    end

    local slowMultiplier = 1 - (self.PillarCount * (properties.PillarSlow or 0.15))
    gameClass:AddPayloadSpeedMultiplier("DoffyPillars", slowMultiplier)
end

function ExpeditionDressrosaBoss.TriggerStrings(self: Class)
    local owner = self.Owner
    local properties = self.Properties
    local gameClass = owner.GameClass

    local stringCount = properties.StringCount
    local stringDuration = properties.StringDuration
    local killCap = properties.StringKillCap
    local stunDuration = properties.StringStunDuration

    if not owner or not next(owner) or not owner.Alive then
        return
    end

    local units = EnemyPassiveUtils:GetRandomUnits(owner, {
        Amount = stringCount,
        Filter = function(unit: UnitClass.Class)
            return not unit:IsFarm() and not unit:IsClone() and not unit:GetAttribute("DoffyBossString")
        end
    })

    if #units == 0 then
        return
    end

    for _, unit in units do
        if not unit or not next(unit) then
            continue
        end
        unit:SetAttribute("DoffyBossString", owner:GetId())

        local stringMaid = Maid.new()
        self.Maid:Add(stringMaid)

        local killCount = 0
        stringMaid:Add(unit.Takedown:Connect(function()
            killCount += 1
            if killCount >= killCap then
                unit:Stun({
                    Duration = stunDuration,
                    Source = owner:GetId()
                })
                stringMaid:Destroy()
            end
        end))

        stringMaid:Add(function()
            if unit and next(unit) and unit:IsActive() then
                unit:SetAttribute("DoffyBossString", nil)
            end
        end)

        stringMaid:Add(owner.TimeManager:delay(stringDuration, function()
            stringMaid:Destroy()
        end))

        stringMaid:Add(unit.Destroyed:Once(function()
            stringMaid:Destroy()
        end))
    end
end

function ExpeditionDressrosaBoss.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return ExpeditionDressrosaBoss
