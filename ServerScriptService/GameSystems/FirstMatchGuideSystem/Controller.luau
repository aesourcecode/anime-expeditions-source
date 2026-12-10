local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Actions = require(script.Parent.Actions)
local Config = require(script.Parent.Config)
local EnemyHold = require(script.Parent.EnemyHold)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

type Options = {
    LastReadyAt: number?,
    OnCompleted: (() -> ())?
}

local Controller = {}
Controller.__index = Controller

type Prompt = {
    Token: string,
    Step: number,
    Reason: string,
    Plan: Actions.Plan?,
    Threat: any?,
    Hold: EnemyHold.Class,
    ExistingUnits: { [any]: boolean }?,
    UpgradeCount: number,
    UpgradeGoal: number?
}

export type Class = typeof(setmetatable(
    {} :: {
        Match: any,
        GamePlayer: any,
        Player: Player,
        Maid: Maid.Class,
        Random: Random,
        AttemptId: string,
        StartedAt: number,
        NextPromptAt: number,
        NextPlanAt: number,
        LastReadyAt: number,
        PlacementPrompts: number,
        LeakAreas: { Vector3 },
        PromptedThreats: { [any]: boolean },
        InitialHandled: boolean,
        ManualReplay: boolean,
        OnCompleted: (() -> ())?,
        Ready: boolean,
        Destroyed: boolean,
        Prompt: Prompt?,
        Status: string?,
        LastUnavailable: string?
    },
    Controller
))

function Controller.new(match, player: Player, options: Options?): Class
    local now = os.clock()
    local options = options or {}
    local lastReadyAt = options.LastReadyAt or 0
    -- Keep history across controller replacement/admin replay, but not a new attempt.
    local history = match.FirstMatchGuideLeakHistory
    if not history or history.AttemptId ~= match.AttemptID then
        history = {
            AttemptId = match.AttemptID,
            Areas = {},
            Threats = setmetatable({}, { __mode = "k" })
        }
        match.FirstMatchGuideLeakHistory = history
    end
    local self: Class = setmetatable({
        Match = match,
        Player = player,
        GamePlayer = match:GetGamePlayer(player),
        AttemptId = match.AttemptID,
        StartedAt = now,
        NextPromptAt = 0,
        NextPlanAt = 0,
        LastReadyAt = lastReadyAt,
        PlacementPrompts = 0,
        LeakAreas = history.Areas,
        PromptedThreats = history.Threats,
        InitialHandled = #history.Areas > 0,
        ManualReplay = false,
        OnCompleted = options.OnCompleted,
        Ready = options.LastReadyAt ~= nil and now - lastReadyAt <= Config.ClientHeartbeatTimeout,
        Destroyed = false,
        Maid = Maid.new(),
        Random = Random.new(player.UserId)
    }, Controller)

    self:SetStatus("Watching for missed placements and enemies near the exit")
    for _, signal in { match.GamePlayerAdded, match.GameEnded, match.Destroying } do
        self.Maid:GiveTask(signal:Connect(function()
            self:Destroy()
        end))
    end
    self.Maid:GiveTask(match.GamePlayerRemoving:Connect(function(leavingPlayer: Player)
        if leavingPlayer == player then
            self:Destroy()
        end
    end))
    self.Maid:GiveTask(Players.PlayerRemoving:Connect(function(leavingPlayer: Player)
        if leavingPlayer == player then
            self:Destroy()
        end
    end))

    local elapsed = 0
    self.Maid:GiveTask(RunService.Heartbeat:Connect(function(delta: number)
        elapsed += delta
        if elapsed < Config.CheckInterval then
            return
        end
        elapsed = 0

        local success, message = xpcall(function()
            self:Step(os.clock())
        end, debug.traceback)
        if not success then
            warn(`[FirstMatchGuide] {message}`)
            self:Destroy()
        end
    end))
    return self
end

-- Readiness is tracked centrally so a replay can use the already-connected client.
function Controller.MarkReady(self: Class, now: number)
    if self.Destroyed then
        return
    end
    self.Ready = true
    self.LastReadyAt = now
    local success, message = xpcall(function()
        self:Send()
        self:Step(now)
    end, debug.traceback)
    if not success then
        warn(`[FirstMatchGuide] {message}`)
        self:Destroy()
    end
end

function Controller.RequestReplay(self: Class)
    if self.Destroyed then
        return
    end
    self:Finish("Restarted")
    self.ManualReplay = true
    self.InitialHandled = #self.LeakAreas > 0
    self.PlacementPrompts = 0
    self.StartedAt = os.clock()
    self.NextPlanAt = 0
    self.LastUnavailable = nil
    self:SetStatus("Guide re-enabled; watching for missed placements and new leak areas")
    self:Step(os.clock())
end

function Controller.SetStatus(self: Class, status: string?)
    if self.Status == status then
        return
    end
    self.Status = status
    self.Player:SetAttribute("FirstMatchGuideStatus", status)
end

function Controller.Log(self: Class, event: string, reason: string)
    Nodes.LOG_CUSTOM_EVENT:FireSelf(self.Player, "First Match Guide", 1, {
        [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = event,
        [Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = reason,
        [Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = tostring(self.Match:GetWave())
    })
end

function Controller.Send(self: Class)
    local prompt = self.Prompt
    local plan = prompt and prompt.Plan
    if not prompt or not plan then
        return
    end

    local payload = {
        Token = prompt.Token,
        Step = prompt.Step,
        Reason = prompt.Reason,
        Action = plan.Kind,
        UpgradeCount = prompt.UpgradeCount
    }
    if plan.Kind == "Place" then
        payload.SlotIndex = plan.SlotIndex
        payload.Asset = plan.Asset
        payload.Position = plan.CFrame.Position - Vector3.new(0, plan.HalfHeight, 0)
    else
        payload.UnitId = plan.UnitId
        payload.Position = plan.Unit:GetCFrame().Position
        payload.TargetUpgrade = plan.TargetUpgrade
        payload.UpgradeStep = prompt.UpgradeCount - assert(prompt.UpgradeGoal) + plan.TargetUpgrade
    end
    Nodes.FIRST_MATCH_GUIDE_STATE:FireClient(self.Player, payload)
end

function Controller.Fund(self: Class, plan: Actions.Plan, reservedUpgrades: number)
    local target = Actions.GetFundingTarget(self.GamePlayer, plan, reservedUpgrades)
    assert(target, "Guide action has an invalid cost")

    local balance = self.GamePlayer:GetYen()
    assert(type(balance) == "number" and balance == balance and math.abs(balance) < math.huge, "Invalid match Yen")
    local shortfall = math.max(0, target - balance)
    if shortfall > 0 then
        self.GamePlayer:AddYen(shortfall)
    end
end

-- Every action enters here once. Readiness and polling never award Yen.
function Controller.SetAction(self: Class, plan: Actions.Plan, reservedUpgrades: number)
    local prompt = assert(self.Prompt)
    prompt.Plan = plan
    prompt.Step += 1
    self:Fund(plan, reservedUpgrades)
    self:SetStatus(if plan.Kind == "Upgrade" then "Paused: upgrade your unit" else "Paused: place a unit")
    self:Send()
    if prompt.Step == 1 then
        -- Record shown guidance before analytics; a logging error must not erase it. A
        -- shown leak lesson also handles the initial NoPlacement help.
        self.InitialHandled = true
        if prompt.Reason == "ApproachingBase" and prompt.Threat and plan.Point then
            self.PromptedThreats[prompt.Threat] = true
            table.insert(self.LeakAreas, plan.Point)
        end
    end
    self:Log(if prompt.Step == 1 then "Shown" else "UpgradeShown", prompt.Reason)
end

function Controller.Begin(self: Class, plan: Actions.Plan, reason: string, threat)
    if self.Destroyed or self.Prompt then
        return
    end

    local prompt: Prompt = {
        Token = HttpService:GenerateGUID(false),
        Step = 0,
        Reason = reason,
        Threat = threat,
        Hold = EnemyHold.new(self.Match),
        UpgradeCount = 1
    }
    self.Prompt = prompt
    prompt.Hold:Start()

    if not Actions.IsValid(self.GamePlayer, plan, true) then
        self:Finish("ActionUnavailable")
        return
    end

    local reservedUpgrades = 0
    if plan.Kind == "Place" then
        self.PlacementPrompts += 1
        local lessonIndex = math.min(self.PlacementPrompts, #Config.PlacementLessons)
        local lesson = Config.PlacementLessons[lessonIndex]
        prompt.UpgradeCount = lesson.UpgradeCount
        reservedUpgrades = if lesson.ReserveUpgradeYen then lesson.UpgradeCount else 0
        prompt.ExistingUnits = {}
        for _, unit in self.GamePlayer.GameUnits do
            prompt.ExistingUnits[unit] = true
        end
    else
        prompt.UpgradeGoal = plan.TargetUpgrade
    end

    self:SetAction(plan, reservedUpgrades)
end

function Controller.AdvanceUpgrade(self: Class, unit)
    local prompt = assert(self.Prompt)
    if not Actions.IsCombatUnit(unit) then
        self:Finish("ActionUnavailable")
        return
    end
    if unit:GetUpgrade() >= assert(prompt.UpgradeGoal) then
        self:Finish("Completed")
        return
    end

    local plan = Actions.GetUpgradePlan(self.GamePlayer, unit)
    if not plan then
        self:Finish("UpgradeUnavailable")
        return
    end
    self:SetAction(plan, 0)
end

function Controller.Finish(self: Class, result: string)
    local prompt = self.Prompt
    if not prompt then
        return
    end

    -- Clear ownership and release the pause before any UI or analytics calls.
    self.Prompt = nil
    prompt.Hold:Destroy()
    self.NextPromptAt = os.clock() + Config.RecoveryCooldown
    self:SetStatus(if self.Destroyed then nil else "Watching for the next enemy near the exit")

    if result == "Completed" and self.OnCompleted then
        local saved, message = pcall(self.OnCompleted)
        if not saved then
            warn(`[FirstMatchGuide] Could not save replay completion: {message}`)
        end
    end

    local success, message = pcall(function()
        Nodes.FIRST_MATCH_GUIDE_STATE:FireClient(self.Player, nil, prompt.Token)
        self:Log(result, prompt.Reason)
    end)
    if not success then
        warn(`[FirstMatchGuide] {message}`)
    end
end

function Controller.UpdatePrompt(self: Class)
    local prompt = assert(self.Prompt)
    local plan = assert(prompt.Plan)
    local completedUnit = Actions.GetCompletedUnit(self.GamePlayer, plan, prompt.ExistingUnits)
    if completedUnit then
        if plan.Kind == "Place" then
            prompt.UpgradeGoal = prompt.UpgradeCount
            prompt.ExistingUnits = nil
        end
        self:AdvanceUpgrade(completedUnit)
        return
    end

    if not prompt.UpgradeGoal and prompt.Threat and not prompt.Threat.Alive then
        self:Finish("ThreatCleared")
    elseif not Actions.IsValid(self.GamePlayer, plan) then
        self:Finish("ActionUnavailable")
    end
end

function Controller.CanPromptThreat(self: Class, enemy): boolean
    if self.PromptedThreats[enemy] then
        return false
    end
    local cframe = enemy:GetCFrame()
    if not cframe then
        return false
    end
    for _, point in self.LeakAreas do
        local offset = (cframe.Position - point) * Vector3.new(1, 0, 1)
        if offset.Magnitude <= Config.LeakAreaRadius then
            return false
        end
    end
    return true
end

function Controller.GetTrigger(self: Class, now: number)
    local threat = Actions.FindEnemy(self.Match, Config, function(enemy)
        return self:CanPromptThreat(enemy)
    end)
    if threat then
        return "ApproachingBase", threat:GetCFrame().Position, threat
    end
    if self.InitialHandled or now - self.StartedAt < Config.InitialPlacementDelay then
        return
    end
    if Actions.HasCombatUnit(self.GamePlayer) then
        self.InitialHandled = true
        return
    end

    local leadingEnemy = Actions.FindEnemy(self.Match)
    local point = if leadingEnemy then leadingEnemy:GetCFrame().Position else Actions.GetInitialPoint(self.Match)
    return "NoPlacement", point, leadingEnemy
end

function Controller.Step(self: Class, now: number)
    if self.Destroyed then
        return
    end
    local match = self.Match
    local players = match:GetPlayers()
    if
        not match:IsActive()
        or match.Ending
        or match.AttemptID ~= self.AttemptId
        or (not self.ManualReplay and #players ~= 1)
        or not table.find(players, self.Player)
    then
        self:Destroy()
        return
    end
    if not self.Ready then
        return
    end
    if now - self.LastReadyAt > Config.ClientHeartbeatTimeout then
        self:Finish("ClientDisconnected")
        self.Ready = false
        return
    end
    if self.Prompt then
        self:UpdatePrompt()
        return
    end

    -- Real time: higher game speed and time spent inside a hint cannot shorten it.
    if now < self.NextPlanAt then
        return
    end
    if now < self.NextPromptAt or match:IsPaused() then
        return
    end
    self.NextPlanAt = now + Config.ReplanInterval

    local reason, point, threat = self:GetTrigger(now)
    if not point then
        return
    end
    local plan, unavailable = Actions.Choose(match, self.GamePlayer, point, Config, self.Random, threat)
    if plan then
        self.LastUnavailable = nil
        self:Begin(plan, reason, threat)
        return
    end

    self:SetStatus("Help detected, but no legal placement or upgrade is available here")
    unavailable = unavailable or "NoLegalAction"
    if self.LastUnavailable ~= unavailable then
        self.LastUnavailable = unavailable
        self:Log(unavailable, reason)
    end
end

function Controller.Destroy(self: Class)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Maid:Destroy()
    self:Finish("Stopped")
    self:SetStatus(nil)
end

return Controller
