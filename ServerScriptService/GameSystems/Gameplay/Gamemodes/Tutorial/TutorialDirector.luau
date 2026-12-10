local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
const LessonCleanup = require("./LessonCleanup")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local GuideSystem = ServerScriptService.GameSystems.FirstMatchGuideSystem
local EnemyHold = require(GuideSystem.EnemyHold)
local GuideActions = require(GuideSystem.Actions)
local Policy = require(GuideSystem.Policy)

const MATCH = TutorialSteps.Match
const REINFORCE = TutorialSteps.Reinforce
const POLL_INTERVAL = 0.2
const CAPTION_INTERVAL = 4
const CAPTION_LIFETIME = 6
-- The fight waits on kills, not on the player, so this only guards a wave that never
-- dies.
const FIGHT_TIMEOUT = 90
const PLACEMENT_ATTEMPTS = 60
const ESCAPE_CHECK_INTERVAL = 0.5
const ESCAPE_MARGIN = 2
const COVERAGE_STEP = 1

-- The point on the path that is this far from its end.
local function getPointAtRemaining(path: { Vector3 }, remaining: number): Vector3
    local lengths = Policy.GetPathLengths(path)
    local after = 0
    for index = #path - 1, 1, -1 do
        local length = lengths[index]
        if after + length >= remaining then
            local alpha = if length > 0 then 1 - (remaining - after) / length else 0
            return path[index]:Lerp(path[index + 1], alpha)
        end
        after += length
    end
    return path[1]
end

-- Runs the first match lessons in order. Each lesson waits for the real, server-side
-- action; the saved step only advances when that action happened.
local Director = {}
Director.__index = Director

type ReleaseConsumer<Self, PlayerClass> = {
    ActionLine: boolean,
    read HideGuide: (Self) -> ...unknown,
    Hold: EnemyHold.Class?,
    read PlayerClass: PlayerClass & {
        read ClearDialogue: (PlayerClass) -> ...unknown
    }
}

const function hideGuide(player: Player, token: string)
    Nodes.FIRST_MATCH_GUIDE_STATE:FireClient(player, nil, token)
end

local active: { [Player]: any } = {}

function Director.new(match, player: Player)
    local self = setmetatable({
        Match = match,
        Player = player,
        GamePlayer = match:GetGamePlayer(player),
        PlayerClass = PlayerClasses[player],
        Maid = Maid.new(),
        Random = Random.new(player.UserId),
        Hold = nil :: EnemyHold.Class?,
        Token = nil :: string?,
        GuideStep = 0,
        AwaitingAck = nil :: { [string]: boolean }?,
        Acknowledged = nil :: string?,
        ActionLine = false,
        Reinforced = false,
        NextEscapeCheck = 0,
        Destroyed = false
    }, Director)

    active[player] = self
    self.Maid:GiveTask(function()
        if active[player] == self then
            active[player] = nil
        end
    end)
    self.Maid:GiveTask(match.GamePlayerRemoving:Connect(function(leavingPlayer: Player)
        if leavingPlayer == player then
            self:Destroy()
        end
    end))
    self.Maid:Add(task.spawn(function()
        local success, message = xpcall(function()
            self:Run()
        end, debug.traceback)
        if not success then
            warn(`[Tutorial] {message}`)
            self:Release()
            player:SetAttribute("TutorialLesson", nil)
        end
    end))
    return self
end

function Director.IsRunning(self): boolean
    return not self.Destroyed
        and self.Match:IsActive()
        and not self.Match.Ending
        and self.PlayerClass:Get({ "Tutorial", "Status" }) == "Active"
end

function Director.WaitUntil(self, condition: () -> boolean, timeout: number?): boolean
    local deadline = if timeout then os.clock() + timeout else math.huge
    while self:IsRunning() do
        if condition() then
            return true
        end
        if os.clock() >= deadline then
            return false
        end
        -- Time spent paused for a reinforcement doesn't count against this wait.
        local checkStarted = os.clock()
        self:CheckEscape()
        deadline += os.clock() - checkStarted
        task.wait(POLL_INTERVAL)
    end
    return false
end

function Director.Advance(self, step: number)
    Nodes.ADVANCE_TUTORIAL:FireSelf(self.Player, step)
end

-- The tutorial unit says the line in the corner dialogue. Action and Continue lines stay
-- up until the lesson is released; a Continue line's button sends ack.
function Director.Caption(self, text: string, mode: ("Timed" | "Action" | "Continue")?, ack: string?)
    self.ActionLine = mode == "Action" or mode == "Continue"
    self.PlayerClass:SendDialogue({
        Unit = MATCH.Unit,
        Text = text,
        Mode = mode or "Timed",
        Lifetime = CAPTION_LIFETIME,
        Ack = ack
    })
end

-- Waits for one of acks from the client. Nil when the tutorial stops or keepWaiting()
-- turns false first.
function Director.AwaitAck(self, acks: { string }, keepWaiting: () -> boolean): string?
    local awaiting = {}
    for _, ack in acks do
        awaiting[ack] = true
    end
    self.AwaitingAck = awaiting
    self.Acknowledged = nil
    self:WaitUntil(function()
        return self.Acknowledged ~= nil or not keepWaiting()
    end)
    local ack = self.Acknowledged
    self.AwaitingAck = nil
    self.Acknowledged = nil
    return ack
end

function Director.HoldMatch(self)
    if self.Hold then
        return
    end
    local hold = EnemyHold.new(self.Match)
    self.Hold = hold
    hold:Start()
end

-- Clears the on-screen guide but keeps the match held.
function Director.HideGuide(self: LessonCleanup.HideGuideConsumer<Player>)
    LessonCleanup.hideGuide(self, hideGuide)
end

-- Ends the current lesson's pause and on-screen guide.
function Director.Release<Self, PlayerClass>(self: Self & ReleaseConsumer<Self, PlayerClass>)
    LessonCleanup.release(self, {
        ClearDialogue = function()
            self.PlayerClass:ClearDialogue()
        end,
        DestroyHold = function(hold: EnemyHold.Class)
            hold:Destroy()
        end,
        HideGuide = function()
            self:HideGuide()
        end
    })
end

-- Drives the existing first match guide overlay (hotbar outline, placement marker,
-- upgrade outline).
function Director.ShowGuide(self, payload: { [string]: any })
    if not self.Token then
        self.Token = HttpService:GenerateGUID(false)
        self.GuideStep = 0
    end
    self.GuideStep += 1
    payload.Token = self.Token
    payload.Step = self.GuideStep
    payload.Reason = "Tutorial"
    payload.UpgradeCount = payload.UpgradeCount or 1
    Nodes.FIRST_MATCH_GUIDE_STATE:FireClient(self.Player, payload)
end

function Director.Fund(self, cost: number?)
    if type(cost) ~= "number" or cost ~= cost or cost >= math.huge then
        return
    end
    local shortfall = cost - self.GamePlayer:GetYen()
    if shortfall > 0 then
        self.GamePlayer:AddYen(shortfall)
    end
end

function Director.FindUnit(self, asset: string, exclude: { [any]: boolean }?)
    for _, unit in self.GamePlayer.GameUnits do
        if (exclude and exclude[unit]) or unit:IsClone() or unit:IsSubUnit() then
            continue
        end
        local unitData = unit:GetUnitData()
        if unitData and unitData.Asset == asset then
            return unit
        end
    end
    return nil
end

-- Points at one of the unit view's buttons (Passives, Targeting, AutoUpgrade). While the
-- view is closed, the overlay outlines the unit on the field so the player opens it
-- first.
function Director.PointAt(self, action: string, unit)
    self:ShowGuide({
        Action = action,
        UnitId = unit.ID,
        Position = unit:GetCFrame().Position
    })
end

-- Says why what the player just did matters, keeping the match held until they press
-- Continue.
function Director.Explain(self, text: string, ack: string, keepWaiting: () -> boolean): boolean
    self:HideGuide()
    self:Caption(text, "Continue", ack)
    return self:AwaitAck({ ack }, keepWaiting) == ack
end

function Director.FindPlacement(self, slotIndex: number, near: Vector3?): Vector3?
    local hotbar = self.GamePlayer.HotbarClass
    local data = hotbar:GetAssetDataFromSlotIndex(slotIndex)
    local id = hotbar:GetAssetIDFromSlotIndex(slotIndex)
    local origin = near or GuideActions.GetInitialPoint(self.Match)
    if not data or not origin then
        return origin
    end

    local halfHeight = UnitUtils:GetUnitBoundingBoxSize(data.Asset).Y / 2
    local map = self.Match.MapClass:GetMap()
    for attempt = 1, PLACEMENT_ATTEMPTS do
        local cframe =
            AutoPlayUtils:GetRandomPlacementCFrame(CFrame.new(origin), 0, 6 + attempt, halfHeight, map, self.Random)
        if cframe and self.GamePlayer:CanPlaceUnit(data, id, cframe, false) == true then
            return cframe.Position - Vector3.new(0, halfHeight, 0)
        end
    end
    return origin
end

function Director.LessonPlace(self, lesson: TutorialSteps.Lesson): boolean
    local slotIndex = lesson.Slot or 1
    local data = self.GamePlayer.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
    if not data then
        return false
    end

    local existing = {}
    for _, unit in self.GamePlayer.GameUnits do
        existing[unit] = true
    end
    self:HoldMatch()
    self:Fund(self.GamePlayer:GetPlacementCost(data))
    self:ShowGuide({
        Action = "Place",
        SlotIndex = slotIndex,
        Asset = data.Asset,
        Position = self:FindPlacement(slotIndex)
    })
    self:Caption(lesson.Text, "Action")
    return self:WaitUntil(function()
        return self:FindUnit(data.Asset, existing) ~= nil
    end)
end

function Director.LessonFight(self, lesson: TutorialSteps.Lesson): boolean
    local captions = lesson.Captions or {}
    local shown = 0
    local nextCaption = os.clock() + CAPTION_INTERVAL
    local targetKills: number = (self.GamePlayer.Replica.Data.TotalKills or 0) + (lesson.Kills or 1)
    self:Caption(lesson.Text)
    return self:WaitUntil(function()
        if shown < #captions and os.clock() >= nextCaption then
            shown += 1
            nextCaption = os.clock() + CAPTION_INTERVAL
            self:Caption(captions[shown])
        end
        return shown >= #captions and (self.GamePlayer.Replica.Data.TotalKills or 0) >= targetKills
    end, FIGHT_TIMEOUT)
end

function Director.LessonUpgrade(self, lesson: TutorialSteps.Lesson): boolean
    local unit = self:FindUnit(MATCH.Unit)
    local plan = unit and GuideActions.GetUpgradePlan(self.GamePlayer, unit)
    if not unit or not plan then
        return false
    end

    self:HoldMatch()
    self:Fund(unit:GetUpgradeCost(plan.TargetUpgrade))
    self:ShowGuide({
        Action = "Upgrade",
        UnitId = plan.UnitId,
        Position = unit:GetCFrame().Position,
        TargetUpgrade = plan.TargetUpgrade,
        UpgradeStep = 1
    })
    self:Caption(lesson.Text, "Action")
    return self:WaitUntil(function()
        return not unit.Replica:IsActive() or unit:GetUpgrade() >= plan.TargetUpgrade
    end) and unit.Replica:IsActive()
end

-- Lessons wait on the player with no timeout; they only give up when the unit is gone or
-- the tutorial stops (Skip Tutorial).
function Director.LessonPassives(self, lesson: TutorialSteps.Lesson): boolean
    local unit = self:FindUnit(MATCH.Unit)
    local passive = unit and next(unit.Replica.Data.Passives or {})
    if not unit or not passive then
        return false
    end
    local function isPlaced(): boolean
        return unit.Replica:IsActive()
    end

    self:HoldMatch()
    while true do
        self:PointAt("Passives", unit)
        self:Caption(lesson.Text, "Action")
        if not self:AwaitAck({ "ViewPassives" }, isPlaced) then
            return false
        end

        -- Hold on the open panel, outlining the passive, until the player has read why it
        -- matters.
        self:ShowGuide({ Action = "PassiveInfo", Passive = passive })
        self:Caption(lesson.Explain or lesson.Text, "Continue", "PassivesUnderstood")
        local ack = self:AwaitAck({ "PassivesUnderstood", "PassivesClosed" }, isPlaced)
        if ack ~= "PassivesClosed" then
            return ack == "PassivesUnderstood"
        end
    end
end

function Director.LessonTargeting(self, lesson: TutorialSteps.Lesson): boolean
    local unit = self:FindUnit(MATCH.Unit)
    if not unit or unit:IsTargetPriorityLocked() or #unit:GetAllowedTargetPriorities() <= 1 then
        return false
    end
    local function isPlaced(): boolean
        return unit.Replica:IsActive()
    end

    local initial = unit:GetTargetPriority()
    self:HoldMatch()
    self:PointAt("Targeting", unit)
    self:Caption(lesson.Text, "Action")
    self:WaitUntil(function()
        return not isPlaced() or unit:GetTargetPriority() ~= initial
    end)
    if not self:IsRunning() or not isPlaced() then
        return false
    end
    return self:Explain(lesson.Explain or lesson.Text, "TargetingUnderstood", isPlaced)
end

function Director.LessonAutoUpgrade(self, lesson: TutorialSteps.Lesson): boolean
    local unit = self:FindUnit(MATCH.Unit)
    if not unit or not unit:IsUpgradeable() or not unit:HasUpgrade() then
        return false
    end
    local function isPlaced(): boolean
        return unit.Replica:IsActive()
    end
    local function isEnabled(): boolean
        return (self.GamePlayer.Replica.Data.AutoUpgradePriorities or {})[unit.ID] ~= nil
    end

    self:HoldMatch()
    self:PointAt("AutoUpgrade", unit)
    self:Caption(lesson.Text, "Action")
    self:WaitUntil(function()
        return not isPlaced() or isEnabled()
    end)
    if not self:IsRunning() or not isPlaced() then
        return false
    end
    return self:Explain(lesson.Explain or lesson.Text, "AutoUpgradeUnderstood", isPlaced)
end

-- The furthest point of the path any of the player's units reaches, as the distance left
-- to the path's end. Nil when none reaches it.
function Director.GetCoverage(self, path: { Vector3 }, lengths: { number }): number?
    local units = {}
    for _, unit in self.GamePlayer.GameUnits do
        if GuideActions.IsCombatUnit(unit) then
            table.insert(units, unit)
        end
    end
    if #units == 0 then
        return nil
    end
    -- Walks back from the path's end, so the first point in range is the furthest one.
    for index = #path - 1, 1, -1 do
        local steps = math.max(1, math.ceil(lengths[index] / COVERAGE_STEP))
        for step = steps, 0, -1 do
            local alpha = step / steps
            local point = path[index]:Lerp(path[index + 1], alpha)
            for _, unit in units do
                if unit:IsPositionInRange(point) then
                    return (Policy.RemainingDistance(lengths, index, alpha))
                end
            end
        end
    end
    return nil
end

-- A path with an enemy that is past every unit's reach and still walking. Returns the
-- path and its coverage.
function Director.FindEscape(self): (any, number?)
    local coverages: { [any]: number | false } = {}
    for _, enemy in self.Match.Enemies do
        if not enemy.Alive or not enemy.Replica then
            continue
        end
        local data = enemy.Replica.Data
        if data.Finished or data.ForcedCFrame or EnemyUtils:IsReversed(data) then
            continue
        end
        local pathIndex = enemy:GetPathIndex()
        local path = self.Match.MapClass:GetPath(pathIndex)
        if not path or #path < 2 then
            continue
        end
        local lengths = Policy.GetPathLengths(path)
        if coverages[pathIndex] == nil then
            coverages[pathIndex] = self:GetCoverage(path, lengths) or false
        end
        local coverage = coverages[pathIndex]
        local remaining = Policy.RemainingDistance(lengths, enemy:GetWaypointIndex(), enemy.PathProgress)
        if coverage and remaining < coverage - ESCAPE_MARGIN then
            return pathIndex, coverage
        end
    end
    return nil, nil
end

-- Holds the match and points at a spot past the units' reach until the player places
-- another unit there.
function Director.Reinforce(self, pathIndex: any, coverage: number)
    local slotIndex = REINFORCE.Slot
    local data = self.GamePlayer.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
    local path = self.Match.MapClass:GetPath(pathIndex)
    if not data or not path then
        return
    end
    local existing = {}
    for _, unit in self.GamePlayer.GameUnits do
        existing[unit] = true
    end

    self:HoldMatch()
    self:Fund(self.GamePlayer:GetPlacementCost(data))
    self:ShowGuide({
        Action = "Place",
        SlotIndex = slotIndex,
        Asset = data.Asset,
        Position = self:FindPlacement(slotIndex, getPointAtRemaining(path, math.max(coverage - REINFORCE.Ahead, 0)))
    })
    self:Caption(REINFORCE.Text, "Action")
    self:WaitUntil(function()
        for _, unit in self.GamePlayer.GameUnits do
            if not existing[unit] and GuideActions.IsCombatUnit(unit) then
                return true
            end
        end
        return false
    end)
    self:Release()
end

-- Once per match, while the match isn't held for a lesson.
function Director.CheckEscape(self)
    if self.Reinforced or self.Hold or os.clock() < self.NextEscapeCheck then
        return
    end
    self.NextEscapeCheck = os.clock() + ESCAPE_CHECK_INTERVAL
    local pathIndex, coverage = self:FindEscape()
    if pathIndex == nil or not coverage then
        return
    end
    self.Reinforced = true
    self:Reinforce(pathIndex, coverage)
end

function Director.Run(self)
    self:Advance(TutorialSteps.Steps.MatchStarted)
    for _, lesson in TutorialSteps.Lessons do
        if not self:IsRunning() then
            break
        end
        -- Every lesson can end without its action (no target or skip), so none holds the
        -- match for good.
        self.Player:SetAttribute("TutorialLesson", lesson.Step)
        local handler = (Director :: any)["Lesson" .. lesson.Kind]
        local completed = handler(self, lesson)
        self:Release()
        if completed and self:IsRunning() then
            self:Advance(lesson.Step)
        end
    end
    self.Player:SetAttribute("TutorialLesson", nil)
    if self:IsRunning() then
        self:Caption("Clear the last waves to win!")
        -- Keeps watching for enemies getting past the units until the match ends.
        self:WaitUntil(function()
            return self.Reinforced
        end)
    end
end

function Director.Destroy(self)
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self:Release()
    self.Player:SetAttribute("TutorialLesson", nil)
    self.Maid:Destroy()
end

-- UI-only beats report back here. Only an ack the current beat waits for counts, and it
-- grants nothing.
Nodes.TUTORIAL_ACKNOWLEDGE:Connect(function(player: Player, ack: unknown)
    local director = active[player]
    if typeof(ack) ~= "string" or not director or not director.AwaitingAck or not director.AwaitingAck[ack] then
        return
    end
    director.Acknowledged = ack
end)

return Director
