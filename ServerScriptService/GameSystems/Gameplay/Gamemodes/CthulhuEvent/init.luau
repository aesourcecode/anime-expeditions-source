local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerClasses = require(game:GetService("ServerStorage").Modules.PlayerClasses)
local Information = require(ReplicatedStorage.Shared.Information)
local EventInfo = require(ReplicatedStorage.Shared.Information.Events.CthulhuEvent)
local Rules = require(ReplicatedStorage.Shared.CthulhuRules)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local BaseEvent = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Event.BaseEvent)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Attacks = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.TelegraphedAttack)
local Gaze = require(script.Gaze)

local CthulhuEvent = {}
CthulhuEvent.__index = CthulhuEvent
setmetatable(CthulhuEvent, BaseEvent)

function CthulhuEvent.new(params)
    local self = setmetatable(
        BaseEvent.new(TableUtils.Merge(params, { Difficulty = "Hard", MapName = "CthulhuEvent" })),
        CthulhuEvent
    )
    self:SetSettings(TableUtils.Merge(self.Settings, { StartingYen = Rules.StartingYen, YenPerKill = 0 }))
    self:UpdateMapData()
    self.Maid:Add(self.GameCreated:Connect(function()
        self:ResetCthulhuMatchState()
        self:SetFarmIncomeEnabled(false)
        self.MapClass.Replica:Set({ "ShowPathVisualizer" }, false)
        self:SetupGroundPlacement()
    end))
    self.Maid:Add(self.GameStarted:Connect(function()
        self:SetFarmIncomeEnabled(false)
        -- Called once per start; avoids accumulating SetEndTime listeners across retries.
        self:AutoEnd(Rules.StageDuration, false)
    end))
    self.Maid:Add(self.EnemyAdded:Connect(function(enemy)
        if enemy:HasModifier("Boss") then
            self:TrackCthulhu(enemy)
        end
    end))
    return self
end

function CthulhuEvent.ResetCthulhuMatchState(self)
    self.MatchToken = {}
    self.BreakthroughGranted = {}
    self.CthulhuEnemy = nil
    self.NextSlamTime = 0
    self.ForcedWeakness = nil
    self.Replica:Set({ "CthulhuWeakness" }, nil)
    self.Replica:Set({ "CthulhuGaze" }, nil)
    self.Replica:Set({ "CthulhuCursedUnit" }, nil)
    self.Attacks = Attacks.ForGame(self)
end

function CthulhuEvent.SetupGroundPlacement(self)
    local map = self.MapClass and self.MapClass:GetMap()
    if not map then
        return
    end

    local folder = map:FindFirstChild("GroundPlacements") or map:FindFirstChild("GroundPlacement")
    if not folder then
        warn("CthulhuEvent: Map is missing GroundPlacements; units cannot place")
        return
    end

    local function tagPart(part: BasePart)
        if not CollectionService:HasTag(part, "GroundPlacement") then
            part:AddTag("GroundPlacement")
        end
        if not CollectionService:HasTag(part, "HillPlacement") then
            part:AddTag("HillPlacement")
        end
        part.CanQuery = true
    end

    if folder:IsA("BasePart") then
        tagPart(folder)
    end
    for _, descendant in folder:GetDescendants() do
        if descendant:IsA("BasePart") then
            tagPart(descendant)
        end
    end
end

function CthulhuEvent.CanPlayerPlaceUnit(
    self,
    player: Player,
    unitData,
    unitId,
    placementCFrame: CFrame,
    silent: boolean?
): boolean
    local map = self.MapClass and self.MapClass:GetMap()
    local spawnPart = map and map:FindFirstChild("CthulhuSpawn", true)
    if not spawnPart or not spawnPart:IsA("BasePart") then
        local gamePlayer = self:GetGamePlayer(player)
        if gamePlayer and not silent then
            gamePlayer.PlayerClass:SendWarning("Arena not ready.", 5)
        end
        return false
    end

    local offset = placementCFrame.Position - spawnPart.Position
    if Vector3.new(offset.X, 0, offset.Z).Magnitude > Rules.ArenaRadius then
        local gamePlayer = self:GetGamePlayer(player)
        if gamePlayer and not silent then
            gamePlayer.PlayerClass:SendWarning("Place closer to the Ancient One.", 5)
        end
        return false
    end

    return true
end

function CthulhuEvent.UpdateScaling(self, parameters)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Event"
    parameters.Type = "CthulhuEvent"
    GameClass.UpdateScaling(self, parameters)
end

function CthulhuEvent.GetWaveIncome(self, wave)
    return 0
end

function CthulhuEvent.IsCthulhuAlive(self, enemy, token)
    return next(self) ~= nil
        and self.MatchToken == token
        and self:IsActive()
        and self.CthulhuEnemy == enemy
        and next(enemy) ~= nil
        and enemy.Alive == true
end

function CthulhuEvent.TrackCthulhu(self, enemy)
    if self.CthulhuEnemy then
        return
    end
    self.CthulhuEnemy = enemy
    local token = self.MatchToken
    self:ApplyIncantation(enemy)
    local gaze = Gaze.new(self, enemy, self.Attacks, Rules.Gaze)
    self.GameMaid:Add(gaze)
    self.GameMaid:Add(enemy.Died:Once(function()
        self.Attacks:CancelAll("BossDefeated")
        gaze:Destroy()
        if self.CthulhuEnemy == enemy then
            self.CthulhuEnemy = nil
        end
        task.defer(function()
            if next(self) and self.MatchToken == token and self:IsActive() then
                self:End(true)
            end
        end)
    end))
    self.GameMaid:Add(enemy.Destroyed:Once(function()
        if self.CthulhuEnemy == enemy then
            self.CthulhuEnemy = nil
            self.Attacks:CancelAll("BossRemoved")
            gaze:Destroy()
        end
    end))
    self.GameMaid:Add(enemy.HealthChanged:Connect(function(health)
        self:CheckAndHandleBreakthroughs(enemy, health)
    end))
end

function CthulhuEvent.CheckAndHandleBreakthroughs(self, enemy, health)
    if not next(enemy) or self.CthulhuEnemy ~= enemy or not self:IsActive() then
        return
    end
    local maxHealth = enemy:GetMaxHealth()
    if not maxHealth or maxHealth <= 0 then
        return
    end
    local remain = (health or enemy:GetHealth()) / maxHealth
    for _, threshold in Rules.BreakthroughThresholds do
        if remain <= threshold and not self.BreakthroughGranted[threshold] then
            self.BreakthroughGranted[threshold] = true
            for _, gamePlayer in self.GamePlayers do
                gamePlayer:AddYen(Rules.YenPerBreakthrough)
            end
            if remain > 0 then
                self:QueueSlam(enemy)
            end
        end
    end
end

function CthulhuEvent.GetSlamCenter(self)
    local map = self.MapClass and self.MapClass:GetMap()
    local spawnPart = map and map:FindFirstChild("CthulhuSpawn", true)
    if spawnPart and spawnPart:IsA("BasePart") then
        return spawnPart.Position
    end
    local boss = self.CthulhuEnemy
    local cframe = boss and next(boss) and boss:GetCFrame()
    return cframe and cframe.Position or nil
end

-- Match the horizontal boundary used by placement.
function CthulhuEvent.IsInArena(self, position)
    local center = self:GetSlamCenter()
    if not center or typeof(position) ~= "Vector3" then
        return false
    end
    local offset = position - center
    return Vector2.new(offset.X, offset.Z).Magnitude <= Rules.ArenaRadius
end

-- Include lower authored platforms without moving the visible warning plane.
function CthulhuEvent.GetRoarDepth(self, center)
    local map = self.MapClass and self.MapClass:GetMap()
    local bottom = center.Y - 1
    if map then
        for _, tag in { "GroundPlacement", "HillPlacement" } do
            for _, part in CollectionService:GetTagged(tag) do
                if part:IsA("BasePart") and part:IsDescendantOf(map) then
                    local frame, size = part.CFrame, part.Size
                    local offset = part.Position - center
                    if Vector2.new(offset.X, offset.Z).Magnitude - size.Magnitude / 2 > Rules.ArenaRadius then
                        continue
                    end
                    local halfHeight = (
                        math.abs(frame.RightVector.Y) * size.X
                        + math.abs(frame.UpVector.Y) * size.Y
                        + math.abs(frame.LookVector.Y) * size.Z
                    ) / 2
                    bottom = math.min(bottom, part.Position.Y - halfHeight - 1)
                end
            end
        end
    end
    return center.Y - bottom
end

-- Project below the actor so overhead geometry cannot capture the warning.
function CthulhuEvent.GetGroundPosition(self, position)
    local map = self.MapClass and self.MapClass:GetMap()
    if not map then
        return nil
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { map }
    params.RespectCanCollide = true
    local hit = workspace:Raycast(position, Vector3.new(0, -100, 0), params)
    return hit and hit.Position or nil
end

function CthulhuEvent.QueueSlam(self, enemy)
    local token = self.MatchToken
    local now = self.TimeManager.Time
    local scheduled = math.max(now, self.NextSlamTime)
    self.NextSlamTime = scheduled + Rules.Slam.Interval
    self.GameMaid:Add(self.TimeManager:Delay(scheduled - now, function()
        if self:IsCthulhuAlive(enemy, token) then
            self:TriggerSlam()
        end
    end))
end

function CthulhuEvent.TriggerSlam(self)
    local boss, token = self.CthulhuEnemy, self.MatchToken
    if not boss or not self:IsCthulhuAlive(boss, token) then
        return
    end
    local areas = {}
    for _, target in
        require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.TelegraphedAttack.Targets).Get(self, {
            Players = true
        })
    do
        if not self:IsInArena(target.Position) then
            continue
        end
        local ground = self:GetGroundPosition(target.Root.Position)
        if ground then
            local duplicate = false
            for _, area in areas do
                if (area.CFrame.Position - ground).Magnitude < Rules.Slam.Radius then
                    duplicate = true
                    break
                end
            end
            if not duplicate then
                table.insert(areas, {
                    Shape = "Circle",
                    CFrame = CFrame.new(ground),
                    Radius = Rules.Slam.Radius,
                    Height = Rules.Slam.Height
                })
            end
        end
    end
    if #areas == 0 then
        return
    end
    return self.Attacks:Cast({
        Areas = areas,
        Targets = { Players = true },
        Windup = Rules.Slam.Windup,
        Color = Rules.Presentation.Color,
        Label = "ERUPTION",
        IsValid = function()
            return self:IsCthulhuAlive(boss, token)
        end,
        Presentation = { Kind = "Cthulhu.Slam", EnemyId = tostring(boss:GetId()) },
        VisualDuration = Rules.Presentation.VisualDuration,
        OnHit = function(target)
            if not self:IsInArena(target.Position) then
                return
            end
            local loss = math.min(Rules.SlamYenLoss, math.max(0, target.GamePlayer:GetGameCurrency("Yen")))
            target.GamePlayer:RemoveYen(loss)
            target.GamePlayer:SendGameWarning({
                Text = "Hit by Eruption!",
                SubText = "Move out of the marked area before it fills. Up to 25,000 yen lost.",
                Duration = 4,
                UseOsTime = true
            })
        end
    })
end

function CthulhuEvent.TriggerRoar(self, boss)
    local token = self.MatchToken
    if not self:IsCthulhuAlive(boss, token) then
        return
    end
    local center = self:GetSlamCenter()
    if not center then
        return
    end
    return self.Attacks:Cast({
        Areas = {
            {
                Shape = "Circle",
                CFrame = CFrame.new(center),
                Radius = Rules.ArenaRadius,
                Height = 1000,
                Depth = self:GetRoarDepth(center)
            }
        },
        Targets = { Units = true },
        Windup = Rules.Roar.Windup,
        Color = Rules.Presentation.Color,
        Label = "ROAR",
        IsValid = function()
            return self:IsCthulhuAlive(boss, token)
        end,
        Presentation = { Kind = "Cthulhu.Roar", EnemyId = tostring(boss:GetId()) },
        VisualDuration = Rules.Presentation.VisualDuration,
        OnHit = function(target)
            target.Unit:Stun({ Duration = Rules.Roar.Duration, Source = boss:GetId() })
        end
    })
end

function CthulhuEvent.GetCurrentWeakness(self)
    return Rules.GetWeakness(os.time())
end

function CthulhuEvent.DamageMatchesWeakness(self, info, weakness)
    local unit = info.Unit
    if weakness == "Physical" or weakness == "Magical" then
        local archetype = info.Archetype or (unit and next(unit) and unit.GetArchetype and unit:GetArchetype())
        return archetype == weakness
    elseif weakness == "FollowUp" then
        return info.AttackType == "FollowUp"
    elseif weakness == "Crit" then
        return info.IsCrit == true
    elseif weakness == "Burn" or weakness == "Bleed" then
        return info.AttackType == "StatusEffect"
            and info.DamageType ~= nil
            and (info.DamageType == weakness or Information.StatusEffects:HasTag(info.DamageType, weakness))
    elseif weakness == "Summons" then
        return info.IsSummon == true
            or (unit ~= nil and next(unit) ~= nil and unit.GetMetaValue ~= nil and unit:GetMetaValue("Summoner") ~= nil)
    end
    return false
end

function CthulhuEvent.ApplyIncantation(self, enemy)
    local weakness = self.ForcedWeakness or self:GetCurrentWeakness()
    self.Replica:Set({ "CthulhuWeakness" }, weakness)
    self.GameMaid:Add(enemy:BeforeDamageTaken(function(info)
        if type(info.Damage) == "number" and info.Damage > 0 and self:DamageMatchesWeakness(info, weakness) then
            info.Damage *= 1 + Rules.WeaknessBonus
        end
    end))
end

-- Retry validation uses the same server clock gate as initial party entry.
function CthulhuEvent.VerifyAllPlayersCanPlay(self)
    local now = os.time()
    if not EventInfo:IsPlayWindowOpen(now) then
        return false
    end
    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            return false
        end
        if EventInfo:HasWonWindow(playerClass.Replica.Data, EventInfo:GetPlayWindowStart(now)) then
            return false
        end
    end
    return BaseEvent.VerifyAllPlayersCanPlay(self)
end

function CthulhuEvent.Start(self)
    local windowStart = EventInfo:GetPlayWindowStart(os.time())
    for _, player in self:GetPlayers() do
        local playerClass = PlayerClasses[player]
        if playerClass and EventInfo:HasWonWindow(playerClass.Replica.Data, windowStart) then
            self:SendWarning("A player already defeated the Ancient One this hour.")
            return false
        end
    end

    -- An admitted match still initializes if its entry window closed during loading.
    self.PlayWindowStart = windowStart
    return GameClass.Start(self)
end

function CthulhuEvent.IsRestartDisabled(self)
    if self.Result == true and self.PlayWindowStart == EventInfo:GetPlayWindowStart(os.time()) then
        return true
    end
    return not self:VerifyAllPlayersCanPlay()
end

function CthulhuEvent.TryClaimWin(self, player): boolean
    local windowStart = self.PlayWindowStart
    local playerClass = PlayerClasses[player]
    local gamePlayer = self:GetGamePlayer(player)
    if windowStart == nil or not playerClass or not gamePlayer or gamePlayer.PlayerClass ~= playerClass then
        return false
    end
    if EventInfo:HasWonWindow(playerClass.Replica.Data, windowStart) then
        return false
    end

    -- Persist the claim before reward callbacks can yield or run again. Keep the last won
    -- window after the hourly counter expires to reject late replays.
    local eventData = table.clone(playerClass:Get({ "EventData", EventInfo.DataKey }) or {})
    eventData.LastWinWindow = windowStart
    playerClass:Set({ "EventData", EventInfo.DataKey }, eventData)

    -- A late victory belongs to the match's original interval, not the new hour.
    if windowStart == EventInfo:GetPlayWindowStart(os.time()) then
        playerClass:Set({ "TrackCounter", EventInfo:GetWinCounterKey() }, {
            Count = 1,
            ExpiresAt = windowStart + EventInfo.SpawnInterval
        })
    end
    return true
end

function CthulhuEvent.GetDisplayedRewards(self, player, isVictory, endInfo)
    if isVictory and not self:TryClaimWin(player) then
        return {}, {}
    end
    return GameClass.GetDisplayedRewards(self, player, isVictory, endInfo)
end

return CthulhuEvent
