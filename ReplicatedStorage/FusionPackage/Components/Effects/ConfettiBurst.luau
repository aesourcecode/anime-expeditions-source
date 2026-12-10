local TweenService = game:GetService("TweenService")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Lifetime: Fusion.UsedAs<number>?,
    Enabled: Fusion.UsedAs<boolean>,
    [any]: any
}

local random = Random.new()
local sizes = { 2, 4, 6 }
local confettiColors = {
    Color3.fromRGB(255, 102, 102), -- Soft Red
    Color3.fromRGB(255, 178, 102), -- Orange
    Color3.fromRGB(255, 255, 102), -- Yellow
    Color3.fromRGB(102, 255, 178), -- Light Green
    Color3.fromRGB(102, 204, 255), -- Sky Blue
    Color3.fromRGB(153, 102, 255), -- Purple
    Color3.fromRGB(255, 102, 204) -- Pink
}

local cachedValues = {
    Progress = table.create(100),
    Transparency = table.create(100)
}

local cachedParticles = table.create(100)

task.spawn(function()
    for t = 0, 300 do
        local alpha = t / 300
        local progress = TweenService:GetValue(alpha, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
        cachedValues.Progress[t] = progress
        cachedValues.Transparency[progress] = 1 - math.sin(progress * math.pi)
    end

    for i = 1, 100 do
        local angle = random:NextNumber(0, math.pi * 2)
        local speed = random:NextNumber(1, 4)
        local decay = random:NextNumber(0.98, 0.99)
        local drift = random:NextNumber(-0.005, 0.005)
        cachedParticles[i] = {
            Size = sizes[random:NextInteger(1, #sizes)],
            Color = confettiColors[random:NextInteger(1, #confettiColors)],
            StartPos = UDim2.fromScale(0.5, 0.475),
            Velocity = Vector2.new(math.cos(angle) * speed, math.sin(angle) * speed),
            Decay = decay,
            Drift = drift,
            Rotation = random:NextNumber(0, 360),
            RotationSpeed = random:NextNumber(-180, 180),
            Positions = table.create(300)
        }

        for t = 0, 300 do
            local progress = t / 300
            local velocity = cachedParticles[i].Velocity * (cachedParticles[i].Decay ^ (progress * 150))
            local driftOffset = cachedParticles[i].Drift * progress * 50
            cachedParticles[i].Positions[cachedValues.Progress[t]] = cachedParticles[i].StartPos
                + UDim2.fromScale(velocity.X * progress + driftOffset, velocity.Y * progress + progress * 0.5)
        end
    end
end)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local isVisible = props.Enabled
    local lifetime = props.Lifetime or 2
    local startTime = os.clock()
    local osClock = scope:OsClock(1 / 60)
    local progressTween = scope:Computed(function(use, scope: typeof(scope))
        local progress = math.round(math.clamp((use(osClock) - startTime) / lifetime, 0, 1) * 300)
        return cachedValues.Progress[progress] or 0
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

            scope:ForPairs(
                table.create(peek(props.Count) or 16, true),
                function(use, scope: Fusion.Scope, index: number)
                    local parameters = table.remove(cachedParticles, 1)
                    table.insert(cachedParticles, parameters)

                    local position = scope:Computed(function(use, scope: typeof(scope))
                        local progressTween = use(progressTween)
                        return parameters.Positions[progressTween] or parameters.StartPos
                    end)

                    local rotation = scope:Computed(function(use, scope: typeof(scope))
                        return parameters.Rotation + parameters.RotationSpeed * use(progressTween)
                    end)

                    return index,
                        scope:New "Frame" {
                            Size = UDim2.fromOffset(parameters.Size, parameters.Size * 2),
                            Position = position,
                            Rotation = rotation,
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundColor3 = parameters.Color,
                            BackgroundTransparency = scope:Computed(function(use, scope: typeof(scope))
                                local progressTween = use(progressTween)
                                return cachedValues.Transparency[progressTween] or 0
                            end),
                            ZIndex = 2
                        }
                end
            )
        }
    }

    local cleanupThread
    cleanupThread = task.delay(lifetime, function()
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
