local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")
local Rules = require(ReplicatedStorage.Shared.WinterRules)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Lanterns = require(script.Parent.Lanterns)
local Zone = require(script.Parent.Zone)

--[[
Captives are pinned, frozen enemies tagged CaptiveTag, so units only target them with the
Frozen priority or when nothing else is in range. Freeing one gives every unit its bonus.

Each captive is linked to the lantern named by its marker's Lantern attribute, or the
nearest one. While that lantern is dark the captive can't be targeted or damaged; while
it's lit the captive thaws, and units can only help from within TargetRadius and their own
range.

The captain's ice is a captive too. Breaking it, or passing Captain.ReleaseWave, spawns
the walking captain on the track at the point nearest his marker.
]]

local Captives = {}
Captives.__index = Captives

type Captive = typeof(Rules.Captives.Pool[1])

type Link = {
    Enemy: any,
    Lantern: Lanterns.Lantern,
    IsLit: boolean?
}

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: any,
        Freed: { Captive },
        CaptainIce: any?,
        CaptainCFrame: CFrame?,
        IsCaptainReleased: boolean,
        Links: { Link },
        Maid: Maid.Class
    },
    Captives
))

-- Waypoint index and segment progress, as enemies store them
local function getNearestPathPoint(waypoints: { Vector3 }, position: Vector3): (number, number)
    local bestIndex, bestProgress, bestDistance = 1, 0, math.huge

    for index = 1, #waypoints - 1 do
        local start = waypoints[index]
        local segment = waypoints[index + 1] - start
        local lengthSquared = segment:Dot(segment)
        if lengthSquared == 0 then
            continue
        end

        local progress = math.clamp((position - start):Dot(segment) / lengthSquared, 0, 1)
        local distance = (start + segment * progress - position).Magnitude
        if distance < bestDistance then
            bestIndex, bestProgress, bestDistance = index, progress, distance
        end
    end

    return bestIndex, bestProgress
end

function Captives.new(gameClass, markers: Folder): Class
    local self = setmetatable({
        GameClass = gameClass,
        Freed = {},
        CaptainIce = nil,
        CaptainCFrame = nil,
        IsCaptainReleased = false,
        Links = {},
        Maid = Maid.new()
    }, Captives)

    local picks = TableUtils.Shuffle(Rules.Captives.Pool)
    for index, spot in markers.FrozenUnits:GetChildren() do
        if picks[index] then
            self:SpawnCaptive(spot, picks[index])
        end
    end
    self:SpawnCaptainIce(markers.Captain)

    self.Maid:Add(task.spawn(function()
        self:UpdateLinks(false)
        while true do
            gameClass.TimeManager:Wait(Rules.Captives.ThawInterval)
            self:UpdateLinks(true)
        end
    end))

    return self
end

function Captives.FindLantern(self: Class, marker: BasePart, onlyNamed: boolean?): Lanterns.Lantern?
    local lanterns = self.GameClass.Lanterns
    if not lanterns then
        return nil
    end
    local name = marker:GetAttribute("Lantern")
    if name then
        return lanterns:GetLantern(tostring(name))
    end
    return if onlyNamed then nil else lanterns:GetNearest(marker.Position)
end

function Captives.UpdateLinks(self: Class, canThaw: boolean)
    for index = #self.Links, 1, -1 do
        local link = self.Links[index]
        local enemy = link.Enemy
        if not next(enemy) or not enemy.Alive then
            table.remove(self.Links, index)
            continue
        end

        local isLit = link.Lantern.Radius > 0
        if isLit ~= link.IsLit then
            link.IsLit = isLit
            if isLit then
                enemy:MakeTargetable()
            else
                enemy:MakeUntargetable()
            end
        end
        if isLit and canThaw then
            enemy:TakeDamage(enemy:GetMaxHealth() * Rules.Captives.ThawRate)
        end
    end
end

function Captives.GetHealth(self: Class, enemyType: string, multiplier: number): number
    local gameClass = self.GameClass
    local wave = math.max(gameClass:GetWave(), 1)
    return gameClass:GetEnemyHealth({ Type = enemyType }, wave) * gameClass:GetHealthScaling(wave) * multiplier
end

-- Pinned enemies are drawn at their exact CFrame, so lift the model's root to stand on
-- the marker
local function getStandingCFrame(cframe: CFrame, modelName: string, enemyType: string): CFrame
    local model = AssetLoader:GetEnemyModel(modelName)
    if not model then
        return cframe
    end
    return cframe + EnemyUtils:GetModelOffset(model, EnemyUtils:GetModelScale(model, { Type = enemyType }))
end

function Captives.SpawnFrozen(
    self: Class,
    cframe: CFrame,
    name: string,
    modelName: string,
    healthMultiplier: number,
    subtitle: string,
    lantern: Lanterns.Lantern?
)
    local healthType = Rules.Captives.HealthType
    local enemy = self.GameClass:SpawnEnemy({
        Type = healthType,
        Name = name,
        ModelName = modelName,
        Health = self:GetHealth(healthType, healthMultiplier),
        PathIndex = 1,
        ForcedCFrame = getStandingCFrame(cframe, modelName, healthType),
        DefaultSpeed = 0,
        DisabledBaseDamage = true,
        YenDropDisabled = true,
        BypassPause = true,
        Tags = { Rules.CaptiveTag }
    })
    if not enemy then
        return nil
    end

    enemy:Freeze()
    enemy.Replica:Set({ "Subtitle" }, subtitle)
    self:LimitReach(enemy, lantern)
    if lantern then
        table.insert(self.Links, { Enemy = enemy, Lantern = lantern })
    end
    return enemy
end

-- Also blocks infinite-range and map-wide attacks that skip targeting
function Captives.LimitReach(self: Class, enemy, lantern: Lanterns.Lantern?)
    local radius = Rules.Captives.TargetRadius
    local position = enemy:GetCFrame().Position
    enemy.Replica:Set({ "TargetRadius" }, radius)

    enemy.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
        if lantern and lantern.Radius <= 0 then
            damageInfo.ForcedDamage = 0
            return
        end

        local unit = damageInfo.Unit
        if unit and next(unit) then
            local reach = math.min(radius, unit:GetStat("Range"))
            if not Zone.Contains(position, reach, unit:GetPosition()) then
                damageInfo.ForcedDamage = 0
            end
        end
    end))
end

-- // Captives
function Captives.SpawnCaptive(self: Class, marker: BasePart, captive: Captive)
    local enemy = self:SpawnFrozen(
        marker.CFrame,
        captive.Name,
        captive.ModelName,
        Rules.Captives.HealthMultiplier,
        captive.Text,
        self:FindLantern(marker)
    )
    if not enemy then
        return
    end

    self.Maid:Add(enemy.Died:Once(function()
        self:Free(captive)
    end))
end

function Captives.Free(self: Class, captive: Captive)
    table.insert(self.Freed, captive)
    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            self:ApplyBonus(unit, captive)
        end
    end
    self.GameClass:SendSuccess(`{captive.Name} is free! Every unit gets {captive.Text}.`)
end

function Captives.ApplyBonus(self: Class, unit, captive: Captive)
    unit:ApplyBuff(
        unit,
        TableUtils.Merge(captive.Bonus, {
            Type = "Multiply",
            SourceText = captive.Name
        })
    )
end

-- For units placed after captives were freed
function Captives.ApplyBonuses(self: Class, unit)
    for _, captive in self.Freed do
        self:ApplyBonus(unit, captive)
    end
end

-- // Captain
function Captives.SpawnCaptainIce(self: Class, marker: BasePart)
    local captain = Rules.Captain
    self.CaptainCFrame = marker.CFrame
    self.CaptainIce = self:SpawnFrozen(
        marker.CFrame,
        captain.Name,
        captain.ModelName,
        captain.IceHealthMultiplier,
        `Thaws after wave {captain.ReleaseWave}`,
        self:FindLantern(marker, true)
    )
    if not self.CaptainIce then
        return
    end
    -- Only the Frozen priority targets the ice (TargetingFunctions)
    self.CaptainIce:AddTags({ Rules.CaptainTag })

    self.Maid:Add(self.CaptainIce.Died:Once(function()
        self:ReleaseCaptain()
    end))
end

function Captives.ReleaseCaptain(self: Class)
    if self.IsCaptainReleased then
        return
    end
    self.IsCaptainReleased = true

    local ice = self.CaptainIce
    self.CaptainIce = nil
    if ice and ice.Alive then
        ice:Destroy()
    end

    local captain = self:SpawnCaptain()
    if captain then
        self.GameClass:StartFinale(captain)
    end
end

function Captives.SpawnCaptain(self: Class)
    local gameClass = self.GameClass
    local captain = Rules.Captain
    local waypoints = gameClass.MapClass:GetPath(captain.PathIndex)
    local waypointIndex, pathProgress = getNearestPathPoint(waypoints, self.CaptainCFrame.Position)

    local enemy = gameClass:SpawnEnemy({
        Type = captain.Type,
        Name = captain.Name,
        ModelName = captain.ModelName,
        Health = self:GetHealth(captain.Type, captain.HealthMultiplier),
        PathIndex = captain.PathIndex,
        WaypointIndex = waypointIndex,
        PathProgress = pathProgress,
        BypassPause = true,
        Tags = { Rules.CaptainTag }
    })
    if enemy then
        gameClass:ScaleEnemySpeed(enemy, captain.SpeedMultiplier)
    end
    return enemy
end

function Captives.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Captives
