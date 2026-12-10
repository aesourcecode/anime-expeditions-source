local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local Maid = require("@packages/Maid")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local classToken = ReplicaServer.Token("TimerData")

export type Parameters = {
    Progress: number?,
    Interval: number?,

    DisplayName: string?,
    Formatting: ("Format" | "Convert")?,
    Reverse: boolean?,
    Suffix: string?,
    Hidden: boolean?,
    Paused: number?,
    TimeManager: TimeManager.Class,

    -- Styling
    Passive: string,
    FillColor: (keyof<typeof(Colors)> | Color3)?,
    FillGradient: (keyof<typeof(Colors.Gradients)> | ColorSequence)?,
    TooltipTitle: string?,
    TooltipDescription: string?
}
local DefaultParameters = {
    StartTime = 0,
    Interval = 1,
    DisplayName = "???"
}

local Timer = {}
Timer.__index = Timer

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaServer.Replica,
        Ticked: Signal.Signal<>,
        Changed: Signal.Signal<number>,

        TimeManager: TimeManager.Class,
        Maid: Maid.Class
    },
    Timer
))

function Timer.new(params: Parameters, timeManager: TimeManager.Class?): Class
    local params = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable({
        Replica = ReplicaServer.New({
            Token = classToken,
            Data = params
        }),

        ResumeOffset = 0,
        Ticked = Signal.new(),
        Changed = Signal.new(),

        TimeManager = timeManager or TimeManager.new(),
        Maid = Maid.new()
    }, Timer)

    for key, value in self do
        if Signal:Is(value) then
            self.Maid:Add(value)
        end
    end

    self.Replica:Set({ "StartTime" }, self.TimeManager.Time)
    self:Start()
    return self
end

-- function Timer.Start(self: Class): RBXScriptConnection local connection =
-- RunService.Heartbeat:Connect(function() if self:IsPaused() then return end

--      local startTime = self:GetStartTime()
--      local interval = self:GetInterval()

--      if self.TimeManager.Time - startTime >= interval then
--          self:ResetStartTime()
--          self.Ticked:Fire()
--      end
--  end) self.Maid:Add(connection) return connection end

local MAX_TICKS = 5

function Timer.Start(self: Class): RBXScriptConnection
    local connection = RunService.Heartbeat:Connect(function()
        if self:IsPaused() then
            return
        end

        local interval = self:GetInterval()

        if interval <= 0 then
            return
        end

        local ticksFired = 0

        if self.TimeManager.Time - self:GetStartTime() >= interval and ticksFired < MAX_TICKS then
            self:SetStartTime(self:GetStartTime() + interval)
            self.Ticked:Fire()
            ticksFired += 1
        end
    end)
    self.Maid:Add(connection)
    return connection
end

function Timer.IsPaused(self: Class)
    return self.Replica.Data.Paused ~= nil
end

function Timer.Pause(self: Class)
    if self:IsPaused() then
        return
    end

    self.Replica:Set({ "Paused" }, self.TimeManager.Time)
    self.ResumeOffset = self.TimeManager.Time - self:GetStartTime()
end

function Timer.Resume(self: Class)
    if not self:IsPaused() then
        return
    end

    self:SetStartTime(self.TimeManager.Time - self.ResumeOffset)
    self.ResumeOffset = 0
    self.Replica:Set({ "Paused" }, nil)
end

function Timer.GetPassedTime(self: Class): number
    return self.TimeManager.Time - self:GetStartTime()
end

function Timer.GetStartTime(self: Class): number
    return self.Replica.Data.StartTime
end

function Timer.GetInterval(self: Class): number
    return self.Replica.Data.Interval
end

function Timer.SetInterval(self: Class, interval: number)
    local oldInterval = self:GetInterval()
    if oldInterval == interval then
        return
    end

    self.Replica:Set({ "Interval" }, interval)
    self.Changed:Fire(interval)
end

function Timer.ResetStartTime(self: Class)
    self.Replica:Set({ "StartTime" }, self.TimeManager.Time)
end

function Timer.SetStartTime(self: Class, newTime: number)
    self.Replica:Set({ "StartTime" }, newTime)
end

function Timer.AddProgress(self: Class, value: number)
    local startTime = self:GetStartTime()
    self.Replica:Set({ "StartTime" }, startTime - value)
end

function Timer.Fill(self: Class)
    local interval = self:GetInterval()
    self.Replica:Set({ "StartTime" }, self.TimeManager.Time + interval)
end

-- Returns whether or not the Timer is visible to Players.
function Timer.IsVisible(self: Class): boolean
    return not self.Replica.Data.Hidden
end

-- Toggles the Timer's UI visibility.
function Timer.ToggleVisibility(self: Class, isVisible: boolean?)
    if isVisible == nil then
        isVisible = not self:IsVisible()
    end

    if isVisible then
        self:Hide()
    else
        self:Show()
    end
end

-- Enables the Timer's UI visibility.
function Timer.Show(self: Class)
    self.Replica:Set({ "Hidden" }, nil)
end

-- Disables the Timer's UI visibility.
function Timer.Hide(self: Class)
    self.Replica:Set({ "Hidden" }, true)
end

-- Sets the Timer's display name, shown on the Timer UI.
function Timer.SetDisplayName(self: Class, name: number)
    self.Replica:Set({ "DisplayName" }, name)
end

-- Sets the Timer's value suffix.
function Timer.SetSuffix(self: Class, suffix: string)
    self.Replica:Set({ "Suffix" }, suffix)
end

-- Sets the Timer's value formatting type. Format: 1100 -> 1,100 Convert: 1100 -> 1.1k
function Timer.SetFormatting(self: Class, formatting: "Format" | "Convert")
    self.Replica:Set({ "Formatting" }, formatting)
end

-- Sets the Timer's fill color. If a string is provided, it will use FusionPackage's
-- respective color.
function Timer.SetFillColor(self: Class, color: string | Color3)
    self.Replica:Set({ "FillColor" }, color)
end

-- Sets the Timer's fill gradient. If a string is provided, it will use FusionPackage's
-- respective gradient.
function Timer.SetFillGradient(self: Class, gradient: string | ColorSequence)
    self.Replica:Set({ "FillGradient" }, gradient)
end

-- Sets the Timer's tooltip title, shown to users when they hover over the Timer UI.
function Timer.SetTooltipTitle(self: Class, text: string)
    self.Replica:Set({ "TooltipTitle" }, text)
end

-- Sets the Timer's tooltip description, shown to users when they hover over the Timer UI.
function Timer.SetTooltipDescription(self: Class, text: string)
    self.Replica:Set({ "TooltipDescription" }, text)
end

function Timer.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
    table.freeze(self)
end

return Timer
