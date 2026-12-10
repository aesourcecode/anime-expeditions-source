local TweenService = game:GetService("TweenService")

const Signal = require("@packages/Signal")

--[[
A tween that runs on a TimeManager's time instead of real time, so it slows down, speeds
up and stops with its clock in the middle of playing (a Roblox Tween's length is fixed
once it's made).

Made with `timeManager.TweenService:Create(instance, tweenInfo, goals)`, which stands in
for TweenService. `tweenInfo` is a plain TweenInfo in the clock's seconds:
`timeManager.TweenInfo.new` no longer divides by the clock's speed. The clock steps its
tweens (TimeManager.StepTweens).
]]

local ClockTween = {}
ClockTween.__index = ClockTween

type Lerp = (start: any, goal: any, alpha: number) -> any

export type Class = typeof(setmetatable(
    {} :: {
        Instance: Instance,
        TweenInfo: TweenInfo,
        Goals: { [string]: any },
        Starts: { [string]: any }?, -- taken when it first plays
        Lerps: { [string]: Lerp },
        Elapsed: number,
        PlaybackState: Enum.PlaybackState,
        Completed: Signal.Signal<Enum.PlaybackState>,

        -- Set by the clock, to add it to and take it off the tweens it steps
        OnActiveChanged: ((tween: any, isActive: boolean) -> ())?
    },
    ClockTween
))

local function lerpNumber(start: number, goal: number, alpha: number): number
    return start + (goal - start) * alpha
end

local function lerpUDim(start: UDim, goal: UDim, alpha: number): UDim
    return UDim.new(lerpNumber(start.Scale, goal.Scale, alpha), lerpNumber(start.Offset, goal.Offset, alpha))
end

local function lerpMethod(start: any, goal: any, alpha: number): any
    return start:Lerp(goal, alpha)
end

local LERPS: { [string]: Lerp } = {
    number = lerpNumber,
    UDim = lerpUDim,
    CFrame = lerpMethod,
    Vector3 = lerpMethod,
    Vector2 = lerpMethod,
    UDim2 = lerpMethod,
    Color3 = lerpMethod
}

function ClockTween.new(instance: Instance, tweenInfo: TweenInfo, goals: { [string]: any }): Class
    local lerps = {}
    for property, goal in goals do
        local lerp = LERPS[typeof(goal)]
        local hasProperty = pcall(function()
            return (instance :: any)[property]
        end)
        if not lerp or not hasProperty then
            error(`ClockTween can't tween {instance:GetFullName()}.{property} to a {typeof(goal)}`, 3)
        end
        lerps[property] = lerp
    end

    return setmetatable({
        Instance = instance,
        TweenInfo = tweenInfo,
        Goals = goals,
        Starts = nil,
        Lerps = lerps,
        Elapsed = 0,
        PlaybackState = Enum.PlaybackState.Begin,
        Completed = Signal.new(),
        OnActiveChanged = nil
    }, ClockTween)
end

local function setActive(self: Class, isActive: boolean)
    if self.OnActiveChanged then
        self.OnActiveChanged(self, isActive)
    end
end

function ClockTween.Play(self: Class)
    if self.PlaybackState == Enum.PlaybackState.Playing then
        return
    end

    -- Resumes from a pause; anything else starts from where the instance is now
    if self.PlaybackState ~= Enum.PlaybackState.Paused then
        local starts = {}
        for property in self.Goals do
            starts[property] = (self.Instance :: any)[property]
        end
        self.Starts = starts
        self.Elapsed = 0
    end

    self.PlaybackState = Enum.PlaybackState.Playing
    setActive(self, true)
end

function ClockTween.Pause(self: Class)
    if self.PlaybackState ~= Enum.PlaybackState.Playing then
        return
    end

    self.PlaybackState = Enum.PlaybackState.Paused
    setActive(self, false)
end

-- Stops it where it is, like Tween:Cancel
function ClockTween.Cancel(self: Class)
    local state = self.PlaybackState
    if state ~= Enum.PlaybackState.Playing and state ~= Enum.PlaybackState.Paused then
        return
    end

    self.PlaybackState = Enum.PlaybackState.Cancelled
    setActive(self, false)
    self.Completed:Fire(Enum.PlaybackState.Cancelled)
end

local function apply(self: Class, alpha: number)
    local starts = self.Starts
    if not starts then
        return
    end

    local info = self.TweenInfo
    local eased = TweenService:GetValue(alpha, info.EasingStyle, info.EasingDirection)
    local instance = self.Instance :: any
    for property, goal in self.Goals do
        instance[property] = self.Lerps[property](starts[property], goal, eased)
    end
end

-- Moves it on by `deltaTime` seconds of its clock's time
function ClockTween.Step(self: Class, deltaTime: number)
    if self.PlaybackState ~= Enum.PlaybackState.Playing then
        return
    end

    local info = self.TweenInfo
    local duration = info.Time
    local runTime = if info.Reverses then duration * 2 else duration
    local cycleTime = info.DelayTime + runTime
    local cycles = info.RepeatCount + 1 -- RepeatCount < 0 repeats forever

    self.Elapsed += deltaTime

    if cycles > 0 and self.Elapsed >= cycleTime * cycles then
        apply(self, if info.Reverses then 0 else 1)
        self.PlaybackState = Enum.PlaybackState.Completed
        setActive(self, false)
        self.Completed:Fire(Enum.PlaybackState.Completed)
        return
    end

    local cycleElapsed = if cycleTime > 0 then self.Elapsed % cycleTime else 0
    local runElapsed = cycleElapsed - info.DelayTime
    if runElapsed < 0 then
        return
    end -- still in its delay

    if runElapsed <= duration then
        apply(self, if duration > 0 then runElapsed / duration else 1)
    else
        apply(self, 1 - (runElapsed - duration) / duration)
    end
end

-- What a maid calls (VFXMaid cancels a Roblox Tween): a tween cut short still fires
-- Completed
function ClockTween.Destroy(self: Class)
    if self.PlaybackState == Enum.PlaybackState.Begin then
        -- Never played: still tell whoever is waiting on it
        self.PlaybackState = Enum.PlaybackState.Cancelled
        self.Completed:Fire(Enum.PlaybackState.Cancelled)
    else
        self:Cancel()
    end
    self.Completed:Destroy()
end

return ClockTween
