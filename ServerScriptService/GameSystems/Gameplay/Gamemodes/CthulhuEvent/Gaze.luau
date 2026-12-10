local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Maid = require("@packages/Maid")
local Rules = require(ReplicatedStorage.Shared.CthulhuRules)

local Gaze = {}
Gaze.__index = Gaze

function Gaze.new(gameClass, boss, attacks, config)
    local self = setmetatable({
        Game = gameClass,
        Boss = boss,
        Attacks = attacks,
        Config = config,
        Maid = Maid.new(),
        CurseMaid = Maid.new(),
        Destroyed = false
    }, Gaze)
    self.Maid:Add(self.CurseMaid)
    if Rules.IsGazeConfigured(config) then
        self.NextTime = gameClass.TimeManager.Time + config.Interval
        self.Maid:Add(RunService.Heartbeat:Connect(function()
            self:Step()
        end))
    end
    return self
end

function Gaze:IsTargetValid(unit)
    if self.Destroyed or not next(self.Game) or not self.Game:IsActive() then
        return false
    end
    if not next(self.Boss) or not self.Boss.Alive then
        return false
    end
    if not unit or not next(unit) or unit.IsDestroying or not unit:IsActive() then
        return false
    end
    return self.Game:GetGamePlayerUnits()[unit:GetReplicaID()] == unit
        and self.Game:IsInArena(unit:GetCFrame().Position)
end

function Gaze.CanInteract(gameClass, unit, player, now, deadline, maxDistance)
    if not player or player.Parent ~= game.Players or not gameClass.GamePlayers[player] then
        return false
    end
    if not gameClass:IsActive() or gameClass.TimeManager.Paused or now >= deadline then
        return false
    end
    if not unit or not next(unit) or unit.IsDestroying or not unit:IsActive() then
        return false
    end
    if gameClass:GetGamePlayerUnits()[unit:GetReplicaID()] ~= unit then
        return false
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return root ~= nil
        and humanoid ~= nil
        and humanoid.Health > 0
        and (root.Position - unit:GetCFrame().Position).Magnitude <= maxDistance
end

function Gaze:ClearCurse()
    self.CurseMaid:DoCleaning()
    self.Game.Replica:Set({ "CthulhuCursedUnit" }, nil)
end

function Gaze:ApplyCurse(unit)
    if not self:IsTargetValid(unit) then
        return
    end
    self:ClearCurse()
    for _, data in
        {
            { Stat = "Damage", Value = -self.Config.DamageReduction },
            { Stat = "SPA", Value = self.Config.SPAIncrease }
        }
    do
        data.Type = "Multiply"
        data.SourceText = "Gaze of Madness"
        data.StackId = "CthulhuGaze_" .. data.Stat
        local buff = self.Boss:ApplyBuff(unit, data)
        if buff and next(buff) then
            self.CurseMaid:Add(function()
                if next(buff) and buff.Destroy then
                    buff:Destroy()
                end
            end)
        end
    end
    self.Game.Replica:Set({ "CthulhuCursedUnit" }, unit:GetReplicaID())
    self.CurseMaid:Add(unit.Destroying:Once(function()
        self:ClearCurse()
    end))
end

function Gaze:ClearAttempt()
    local current = self.Current
    self.Current = nil
    if current then
        current.Maid:Destroy()
    end
    if next(self.Game) and self.Game.Replica and not self.Game.Replica.Destroyed then
        self.Game.Replica:Set({ "CthulhuGaze" }, nil)
    end
end

function Gaze:TryBreak(player, current)
    if not current or self.Current ~= current or not self:IsTargetValid(current.Unit) then
        return false
    end
    if
        not Gaze.CanInteract(
            self.Game,
            current.Unit,
            player,
            self.Game.TimeManager.Time,
            current.Deadline,
            self.Config.InteractionRange
        )
    then
        return false
    end
    self:ClearCurse()
    self.Attacks:Cancel(current.AttackId, "GazeBroken")
    self:ClearAttempt()
    return true
end

function Gaze:Begin(unit)
    if self.Current or not Rules.IsGazeConfigured(self.Config) or not self:IsTargetValid(unit) then
        return false
    end
    local maid = Maid.new()
    local current = { Unit = unit, Maid = maid, Deadline = self.Game.TimeManager.Time + self.Config.Windup }
    self.Current = current
    local position = unit:GetCFrame().Position
    local ground = self.Game:GetGroundPosition(position) or position
    local part = Instance.new("Part")
    part.Name = "CthulhuGazePrompt"
    part.Size = Vector3.new(1, 1, 1)
    part.Transparency = 1
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Position = position + Vector3.new(0, 2, 0)
    part.Parent = self.Game.MapClass:GetMap()
    current.Part = part
    maid:Add(part)
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Break Gaze"
    prompt.ObjectText = "Gaze of Madness"
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = self.Config.InteractionRange
    prompt.RequiresLineOfSight = false
    prompt.Parent = part
    maid:Add(prompt.Triggered:Connect(function(player)
        self:TryBreak(player, current)
    end))
    current.AttackId = self.Attacks:Cast({
        Label = "BREAK GAZE",
        Color = Rules.Presentation.Color,
        TargetId = unit:GetReplicaID(),
        Windup = self.Config.Windup,
        Areas = { { Shape = "Circle", CFrame = CFrame.new(ground), Radius = 4, Height = 12 } },
        Targets = { Units = true },
        IsValid = function()
            return (current.Resolved or self.Current == current) and self:IsTargetValid(unit)
        end,
        OnImpact = function()
            current.Resolved = true
            if self.Current == current and self:IsTargetValid(unit) then
                self:ApplyCurse(unit)
            end
            self:ClearAttempt()
        end,
        OnCancel = function()
            if self.Current == current then
                self:ClearAttempt()
            end
        end
    })
    self.Game.Replica:Set({ "CthulhuGaze" }, {
        UnitId = unit:GetReplicaID(),
        BossId = self.Boss:GetId(),
        Deadline = current.Deadline
    })
    maid:Add(unit.Destroying:Once(function()
        self.Attacks:Cancel(current.AttackId, "TargetGone")
    end))
    return true
end

function Gaze:Step()
    if self.Destroyed then
        return
    end
    if not next(self.Game) or not self.Game:IsActive() or not next(self.Boss) or not self.Boss.Alive then
        self:Destroy()
        return
    end
    if self.Current then
        if not self:IsTargetValid(self.Current.Unit) then
            self.Attacks:Cancel(self.Current.AttackId, "TargetGone")
        else
            self.Current.Part.Position = self.Current.Unit:GetCFrame().Position + Vector3.new(0, 2, 0)
        end
        return
    end
    local now = self.Game.TimeManager.Time
    if now < self.NextTime then
        return
    end
    self.NextTime = now + self.Config.Interval
    local units = {}
    for _, unit in self.Game:GetGamePlayerUnits() do
        if self:IsTargetValid(unit) and not unit:IsFarm() and not unit:IsClone() then
            table.insert(units, unit)
        end
    end
    if #units > 0 then
        self:Begin(units[math.random(1, #units)])
    end
end

function Gaze:Destroy()
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    if self.Current then
        self.Attacks:Cancel(self.Current.AttackId, "GazeEnded")
    end
    self:ClearAttempt()
    if next(self.Game) and self.Game.Replica and not self.Game.Replica.Destroyed then
        self:ClearCurse()
    end
    self.Maid:Destroy()
end

return Gaze
