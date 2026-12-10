local RunService = game:GetService("RunService")

local clock = require("./clock")
local logger = require("./logger")
local utility = require("./utility")

local Bezier = require("../obj/Bezier")

local tween = {}

tween.bezier_cache = {} :: { [string]: Bezier.Bezier }

local function fromParams(
    emitClock: clock.Clock?,
    params: string,
    duration: number,
    animator: (alpha: number, deltaTime: number, elapsed: number) -> number?,
    awaitTween: RBXScriptConnection?,
    onFinish: ((organic: boolean) -> ())?,
    startAtZero: boolean?,
    stepAtPriority: number?
)
    local bezier = tween.bezier_cache[params]

    if not bezier then
        local success, points = pcall(function()
            return utility.deserializePath(params)
        end)

        if not success then
            logger.error(`failed to decode bezier path data with error: {points}`)
        end

        -- use 0 accuracy as it saves performance because there is no need to calculate
        -- the length
        bezier = Bezier.new(points, 0)
        tween.bezier_cache[params] = bezier
    end

    local elapsed = 0

    local cleanupStepper

    local function step(deltaTime)
        if emitClock then
            deltaTime *= emitClock.speed
        end

        -- roblox tweens apparently don't start from alpha=0
        if not startAtZero and elapsed == 0 then
            elapsed = math.clamp(elapsed + deltaTime, 0, math.max(duration, 0))
        end

        local t = math.clamp(elapsed / duration, 0, 1)
        local alpha = 1 - bezier:getEase(t).y

        local result = animator(alpha, deltaTime, elapsed)

        if
            (result == nil or (if duration ~= 0 then elapsed >= duration else elapsed > duration))
            and (not awaitTween or not awaitTween.Connected)
        then
            cleanupStepper()

            if onFinish then
                onFinish(true)
            end

            return
        end

        if result then
            elapsed = math.clamp(elapsed + result, 0, math.max(duration, 0.001))
        end
    end

    if not stepAtPriority then
        local connection: RBXScriptConnection
        connection = RunService.RenderStepped:Connect(step)

        cleanupStepper = function()
            connection:Disconnect()
        end

        return connection
    else
        local id = utility.getRandomId()

        RunService:BindToRenderStep(id, stepAtPriority, step)

        local bound = true

        cleanupStepper = function()
            if not bound then
                return
            end

            bound = false

            RunService:UnbindFromRenderStep(id)
        end

        return cleanupStepper
    end
end

local function timer(
    emitClock: clock.Clock?,
    duration: number,
    counter: (deltaTime: number, elapsed: number) -> number?,
    awaitTween: RBXScriptConnection?,
    scope: {}?,
    stepAtPriority: number?
)
    local main = coroutine.running()

    local elapsed = 0

    local cleanupStepper

    local function step(deltaTime)
        if emitClock then
            deltaTime *= emitClock.speed
        end

        local result = counter(deltaTime, elapsed)

        if
            (result == nil or (if duration ~= 0 then elapsed >= duration else elapsed > duration))
            and (not awaitTween or not awaitTween.Connected)
        then
            cleanupStepper()
            task.spawn(main)
            return
        end

        if result then
            elapsed = math.clamp(elapsed + result, 0, math.max(duration, 0.001))
        end
    end

    if not stepAtPriority then
        local connection = RunService.RenderStepped:Connect(step)

        cleanupStepper = function()
            connection:Disconnect()
        end
    else
        local id = utility.getRandomId()

        RunService:BindToRenderStep(id, stepAtPriority, step)

        local bound = true

        cleanupStepper = function()
            if not bound then
                return
            end

            bound = false

            RunService:UnbindFromRenderStep(id)
        end
    end

    if scope then
        table.insert(scope, cleanupStepper)
    end

    coroutine.yield()
end

-- unscaled frame time
function tween.fromParams(
    params: string,
    duration: number,
    animator: (alpha: number, deltaTime: number, elapsed: number) -> number?,
    awaitTween: RBXScriptConnection?,
    onFinish: ((organic: boolean) -> ())?,
    startAtZero: boolean?,
    stepAtPriority: number?
)
    return fromParams(nil, params, duration, animator, awaitTween, onFinish, startAtZero, stepAtPriority)
end

function tween.timer(
    duration: number,
    counter: (deltaTime: number, elapsed: number) -> number?,
    awaitTween: RBXScriptConnection?,
    scope: {}?,
    stepAtPriority: number?
)
    return timer(nil, duration, counter, awaitTween, scope, stepAtPriority)
end

export type Clocked = {
    fromParams: typeof(tween.fromParams),
    timer: typeof(tween.timer)
}

-- same api, with frame time multiplied by the clock's live speed (unscaled when nil)
function tween.with(emitClock: clock.Clock?): Clocked
    if not emitClock then
        return tween
    end

    return {
        fromParams = function(params, duration, animator, awaitTween, onFinish, startAtZero, stepAtPriority)
            return fromParams(emitClock, params, duration, animator, awaitTween, onFinish, startAtZero, stepAtPriority)
        end,

        timer = function(duration, counter, awaitTween, scope, stepAtPriority)
            return timer(emitClock, duration, counter, awaitTween, scope, stepAtPriority)
        end
    }
end

return tween
