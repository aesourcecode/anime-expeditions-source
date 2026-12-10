local TweenService = game:GetService("TweenService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Lifetime: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Enabled: Fusion.UsedAs<boolean>,
    [any]: any
}

local random = Random.new()

local sizes = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 4 }
local _TWEEN_INFO = TweenInfo.new(1.6, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

local cachedValues = {
    Progress = table.create(500),
    DotTransparency = table.create(500),
    GlowTransparency = table.create(500)
}

local cachedParticles = table.create(100)

task.spawn(function()
    for t = 0, 500 do
        local alpha = t / 500
        local progress = TweenService:GetValue(alpha, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
        cachedValues.Progress[alpha] = progress
        cachedValues.DotTransparency[progress] = 1 - (math.sin(progress * math.pi) * 1)
        cachedValues.GlowTransparency[progress] = 1 - (math.sin(progress * math.pi) * 0.2)
    end

    for t = 1, 100 do
        local radius = random:NextNumber(0.5, 1)
        local oscillationPeriod = 1
        local speed = random:NextNumber(0, 1) * (1 - random:NextInteger(0, 1) * 2)
        local thetaOffset = random:NextInteger(0, 360)

        cachedParticles[t] = {}

        for _, progress in cachedValues.Progress do
            local speed = 1 * speed
            local maxRadius = 0.5 * radius
            local oscillationPeriod = 1 * oscillationPeriod

            if oscillationPeriod <= 0 then
                error("oscillationPeriod must be greater than 0")
            end

            local oscillationProgress = math.sin((progress / oscillationPeriod) * math.pi)
            local radius = maxRadius * oscillationProgress

            local theta = progress * speed + thetaOffset

            local x = radius * math.cos(theta)
            local y = radius * math.sin(theta)

            cachedParticles[t][progress] = UDim2.fromScale(0.5 + x, 0.5 + y)
        end
    end
end)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local usedCachedParticles = {}

    local isVisible = props.Enabled
    local color = props.Color
    local gradient = props.Gradient

    local startTime = os.clock()
    local osClock = scope:OsClock(1 / 60)
    local progressTween = scope:Computed(function(use, scope: typeof(scope))
        local osClock = use(osClock)
        local lifetime = use(props.Lifetime) or 2
        local progress = math.round(math.clamp((osClock - startTime) / lifetime, 0, 1) * 500) / 500
        return cachedValues.Progress[progress] or 0
    end)

    local rawDotSet = table.create(peek(props.Count), true)
    do
        for index in rawDotSet do
            local rotation = random:NextNumber(-360, 360)

            rawDotSet[index] = {
                Size = sizes[random:NextInteger(1, #sizes)],
                FinalRot = rotation
            }
        end
    end

    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(gradient)) == "ColorSequence"
    end)
    local dotColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local color: Color3 = use(color)
            local h, s, v = color:ToHSV()
            return Color3.fromHSV(h, math.max(s - 0.2, 0), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)
    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local color: Color3 = use(color)
            local h, s, v = color:ToHSV()
            return Color3.fromHSV(h, math.min(s + 0.6, 1), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local component = scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawDotSet), function(use, scope: Fusion.Scope, index: number, parameters)
                local xGoal, yGoal = parameters.XGoal, parameters.YGoal
                local size = parameters.Size

                local cachedParticle = table.remove(cachedParticles, 1)
                table.insert(cachedParticles, cachedParticle)

                local position = scope:Computed(function(use, scope: typeof(scope))
                    local progressTween = use(progressTween)
                    return cachedParticle[progressTween]
                end)
                local rotation = scope:Computed(function(use, scope: typeof(scope))
                    local progressTween = use(progressTween)
                    return progressTween * parameters.FinalRot
                end)

                local instance = scope:New "Frame" {
                    Size = UDim2.fromOffset(size, size),
                    Position = position,
                    Rotation = rotation,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = dotColor,
                    BackgroundTransparency = scope:Computed(function(use, scope: typeof(scope))
                        local progressTween = use(progressTween)
                        return cachedValues.DotTransparency[progressTween] or 0
                    end),
                    ZIndex = 2,

                    [Children] = {
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(hasGradient) then
                                return scope:New "UIGradient" {
                                    Color = gradient
                                }
                            end
                        end),
                        scope:New "ImageLabel" {
                            Size = UDim2.fromScale(80, 80),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://10088313398",
                            ImageColor3 = glowColor,
                            ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                                local progressTween = use(progressTween)
                                return cachedValues.GlowTransparency[progressTween] or 0
                            end),

                            [Children] = {
                                scope:Computed(function(use, scope: typeof(scope))
                                    if use(hasGradient) then
                                        return scope:New "UIGradient" {
                                            Color = gradient
                                        }
                                    end
                                end)
                            }
                        }
                    }
                }
                return index, instance
            end)
        }
    }
    local cleanupThread
    cleanupThread = task.delay(peek(props.Lifetime) or 2, function()
        scope:doCleanup()
        cleanupThread = nil
    end)
    table.insert(scope, function()
        if cleanupThread then
            pcall(task.cancel, cleanupThread)
        end
    end)

    return component
end
