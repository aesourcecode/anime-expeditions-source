local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

return function(
    scope: Fusion.Scope,
    itemCount: Fusion.UsedAs<number>,
    delayTime: Fusion.UsedAs<number>?,
    countPerDelay: Fusion.UsedAs<number>?
)
    local scope = innerScope(scope, Fusion, State)
    local value = scope:Value(0)
    local connection: RBXScriptConnection? = nil
    local elapsed = 0
    local destroyed = false

    local function stop()
        if connection then
            connection:Disconnect()
            connection = nil
        end
        elapsed = 0
    end

    local function targetCount(): number
        return math.max(0, peek(itemCount) or 0)
    end

    local function tick(deltaTime: number)
        if destroyed then
            return
        end
        elapsed += deltaTime
        local interval = math.max(0, peek(delayTime) or 1 / 60)
        if elapsed < interval then
            return
        end
        -- Do not catch up several updates in one frame after a long frame.
        elapsed = 0

        local target = targetCount()
        local step = math.max(1, peek(countPerDelay) or 1)
        local nextValue = math.min(peek(value) + step, target)
        value:set(nextValue)
        if nextValue >= target then
            stop()
        end
    end

    local function update()
        if destroyed then
            return
        end
        local target = targetCount()
        if peek(value) >= target then
            stop()
            value:set(target)
        elseif not connection then
            elapsed = 0
            connection = RunService.Heartbeat:Connect(tick)
        end
    end

    scope:Observer(countPerDelay):onChange(update)
    scope:Observer(delayTime):onChange(update)
    scope:Observer(itemCount):onBind(update)

    table.insert(scope, function()
        destroyed = true
        stop()
    end)
    return value
end
