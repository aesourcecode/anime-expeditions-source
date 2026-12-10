local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Rules = require(ReplicatedStorage.Shared.WinterRules)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Zone = require(script.Parent.Zone)

--[[
Repeats Calm, Warning and Sweep. Warning shows the edge the storm will come from; Sweep
moves a band Width studs thick across the map along that heading.

Inside the sweeping band, lanterns shrink and burn faster, units lose range and freeze
after FreezeDelay seconds (staying frozen until no part of them is inside), and enemies
are slowed, take more damage and are pushed back further. Captives aren't affected, the
walking captain is.
]]

const FROZEN_ATTRIBUTE = "WinterFrozen"
const NEXT_PHASE = { Calm = "Warning", Warning = "Sweep", Sweep = "Calm" }

local Blizzard = {}
Blizzard.__index = Blizzard

export type Phase = "Calm" | "Warning" | "Sweep"

type UnitState = {
    Footprint: number,
    EnteredAt: number?,
    RemoveRangePenalty: (() -> ())?,
    Thaw: (() -> ())?
}

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: any,
        Config: typeof(Rules.Blizzard),
        Center: Vector3,
        Phase: Phase,
        PhaseStartedAt: number,
        PhaseEndsAt: number,
        Heading: Vector3?, -- direction of travel, picked when a warning starts
        Position: Vector3?, -- the band's center line, only while the storm is on the map
        Random: Random,
        Units: { [any]: UnitState },
        Weakened: { [any]: (() -> ()) | false }, -- false while the enemy is outside
        Maid: Maid.Class
    },
    Blizzard
))

function Blizzard.GetConfig(center: BasePart): typeof(Rules.Blizzard)
    local config = TableUtils.Merge(Rules.Blizzard, center:GetAttributes())
    if config.Width <= 0 then
        config.Width = config.MapRadius * 2
    end
    return config
end

function Blizzard.new(gameClass, center: BasePart): Class
    local self = setmetatable({
        GameClass = gameClass,
        Config = Blizzard.GetConfig(center),
        Center = center.Position,
        Phase = "Calm",
        PhaseStartedAt = 0,
        PhaseEndsAt = 0,
        Heading = nil,
        Position = nil,
        Random = Random.new(),
        Units = {},
        Weakened = setmetatable({}, { __mode = "k" }),
        Maid = Maid.new()
    }, Blizzard)

    for _, enemy in gameClass.Enemies do
        self:TrackEnemy(enemy)
    end
    self:SetPhase("Calm")

    self.Maid:Add(task.spawn(function()
        while true do
            self:Update()
            gameClass.TimeManager:Wait(self.Config.TickRate)
        end
    end))

    return self
end

-- // Phases
function Blizzard.PickHeading(self: Class): Vector3
    local headings = self.Config.Headings
    local angle = if #headings > 0
        then math.rad(headings[self.Random:NextInteger(1, #headings)])
        else self.Random:NextNumber() * math.pi * 2
    return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

-- 0 is just off the near edge, 1 just off the far edge
function Blizzard.GetSweepPosition(self: Class, alpha: number): Vector3
    local travel = self.Config.Width / 2 + self.Config.MapRadius
    return self.Center + (self.Heading :: Vector3) * travel * (alpha * 2 - 1)
end

function Blizzard.SetPhase(self: Class, phase: Phase)
    local config = self.Config
    local now = self.GameClass.TimeManager.Time
    self.Phase = phase
    self.PhaseStartedAt = now
    self.PhaseEndsAt = now + config[`{phase}Duration`]

    if phase == "Calm" then
        self.Heading = nil
        self.Position = nil
    elseif phase == "Warning" then
        self.Heading = self:PickHeading()
        self.Position = self:GetSweepPosition(0) + self.Heading * config.WarningInset
        self.GameClass:SendGameWarning({
            Text = "A blizzard is coming!",
            SubText = "Watch the marked edge. Lanterns in the storm burn faster and shrink.",
            Color = config.Color,
            Duration = config.WarningDuration,
            ShowTimer = true
        })
    end

    self.GameClass.Replica:Set({ "Blizzard" }, {
        Phase = phase,
        Position = self.Position,
        Heading = self.Heading,
        Width = config.Width,
        Length = config.MapRadius * 2,
        Height = config.Height,
        Color = if phase == "Warning" then config.WarningColor else config.Color
    })
end

function Blizzard.IsInside(self: Class, position: Vector3, padding: number?): boolean
    return self.Phase == "Sweep"
        and Zone.InBand(
            self.Position :: Vector3,
            self.Heading :: Vector3,
            self.Config.Width / 2 + (padding or 0),
            position
        )
end

function Blizzard.GetLanternModifiers(self: Class, position: Vector3): (number, number)
    local config = self.Config
    if self:IsInside(position) then
        return config.LanternBurnRate, config.LanternRange
    elseif self.Phase == "Calm" then
        return 1, config.CalmLanternRange
    end
    return 1, 1
end

function Blizzard.Update(self: Class)
    local now = self.GameClass.TimeManager.Time
    if now >= self.PhaseEndsAt then
        self:SetPhase(NEXT_PHASE[self.Phase])
    end

    if self.Phase == "Sweep" then
        local alpha = math.clamp((now - self.PhaseStartedAt) / self.Config.SweepDuration, 0, 1)
        self.Position = self:GetSweepPosition(alpha)
        self.GameClass.Replica:Set({ "Blizzard", "Position" }, self.Position)
    end

    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            self:UpdateUnit(unit, now)
        end
    end
    for enemy, removeSlow in self.Weakened do
        self:UpdateEnemy(enemy, removeSlow)
    end
end

-- // Units
function Blizzard.GetUnitState(self: Class, unit): UnitState
    local state = self.Units[unit]
    if state then
        return state
    end

    local size = UnitUtils:GetUnitBoundingBoxSize(unit:GetUnitName())
    state = { Footprint = math.max(size.X, size.Z) / 2 }
    self.Units[unit] = state
    self.Maid:Add(unit.Destroying:Once(function()
        self.Units[unit] = nil
    end))
    return state
end

function Blizzard.UpdateUnit(self: Class, unit, now: number)
    local config = self.Config
    local state = self:GetUnitState(unit)
    local position = unit:GetPosition()
    local isInside = self:IsInside(position)

    if isInside and not state.RemoveRangePenalty then
        local buff = unit:ApplyBuff(unit, {
            Stat = "Range",
            Type = "Multiply",
            Value = config.RangePenalty,
            IsDebuff = true,
            SourceText = "Blizzard"
        })
        state.RemoveRangePenalty = function()
            if buff and buff.Destroy then
                buff:Destroy()
            end
        end
    elseif not isInside and state.RemoveRangePenalty then
        state.RemoveRangePenalty()
        state.RemoveRangePenalty = nil
    end

    if state.Thaw then
        if not self:IsInside(position, state.Footprint) then
            state.Thaw()
            state.Thaw = nil
        end
    elseif not isInside or not config.FreezesUnits then
        state.EnteredAt = nil
    else
        state.EnteredAt = state.EnteredAt or now
        local freezeDelay = config.ElementFreezeDelay[unit:GetElement()] or config.FreezeDelay
        if now - state.EnteredAt >= freezeDelay then
            state.EnteredAt = nil
            state.Thaw = self:Freeze(unit)
        end
    end
end

function Blizzard.Freeze(self: Class, unit): () -> ()
    local gameClass = self.GameClass

    unit:StopAttack()
    unit:PauseAttackLoop()
    unit:SetPassivesDisabled(true)
    unit:SetAbilitiesDisabled(true)
    unit:SetAttribute(FROZEN_ATTRIBUTE, true)
    gameClass:SetMoveEnabled(unit, false)

    return function()
        if not next(unit) or unit.IsDestroying then
            return
        end

        unit:ResumeAttackLoop()
        unit:SetPassivesDisabled(false)
        unit:SetAbilitiesDisabled(false)
        unit:SetAttribute(FROZEN_ATTRIBUTE, nil)
        gameClass:SetMoveEnabled(unit, true)
        task.defer(unit.NextAttack, unit)
    end
end

-- // Enemies
function Blizzard.TrackEnemy(self: Class, enemy)
    local weakened = self.Weakened
    if weakened[enemy] ~= nil or enemy:HasTag(Rules.CaptiveTag) then
        return
    end
    weakened[enemy] = false

    local config = self.Config
    enemy.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
        if not weakened[enemy] or type(damageInfo.Damage) ~= "number" then
            return
        end

        local unit = damageInfo.Unit
        local element = (unit and next(unit) and unit:GetElement()) or damageInfo.Element
        local bonus = config.ElementDamageTaken[element] or config.DamageTaken
        if damageInfo.AttackType == "StatusEffect" then
            bonus += config.DotDamageTaken
        end
        damageInfo.Damage *= 1 + bonus
    end))

    enemy.Maid:Add(enemy.StatusEffectAdded:Connect(function(effectName: string, _, statusEffect)
        local effectInfo = Information.StatusEffects.Effects[effectName]
        if weakened[enemy] and effectInfo and effectInfo.Reverse and statusEffect.Duration then
            statusEffect.Duration *= 1 + config.PushbackBonus
        end
    end))
end

function Blizzard.UpdateEnemy(self: Class, enemy, removeSlow: (() -> ()) | false)
    local cframe = if enemy.Alive then enemy:GetCFrame() else nil
    local isInside = cframe ~= nil and self:IsInside(cframe.Position)

    if isInside and not removeSlow then
        self.Weakened[enemy] = enemy:AddDebuff("Speed", self.Config.EnemySlow)
    elseif not isInside and removeSlow then
        removeSlow()
        self.Weakened[enemy] = if enemy.Alive then false else nil
    end
end

function Blizzard.Destroy(self: Class)
    self.Maid:Destroy()

    for _, state in self.Units do
        if state.RemoveRangePenalty then
            state.RemoveRangePenalty()
        end
        if state.Thaw then
            state.Thaw()
        end
    end
    for _, removeSlow in self.Weakened do
        if removeSlow then
            removeSlow()
        end
    end
    table.clear(self.Weakened)

    if not self.GameClass.Replica.Destroyed then
        self.GameClass.Replica:Set({ "Blizzard" }, nil)
    end

    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Blizzard
