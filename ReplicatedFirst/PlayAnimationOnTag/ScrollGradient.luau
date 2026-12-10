local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local module = {}
local connected = {}

local function sampleColor(sequence: ColorSequence, t: number): Color3
    local keypoints = sequence.Keypoints

    if t <= keypoints[1].Time then
        return keypoints[1].Value
    end

    if t >= keypoints[#keypoints].Time then
        return keypoints[#keypoints].Value
    end

    for i = 1, #keypoints - 1 do
        local a = keypoints[i]
        local b = keypoints[i + 1]

        if t >= a.Time and t <= b.Time then
            local alpha = (t - a.Time) / (b.Time - a.Time)
            return a.Value:Lerp(b.Value, alpha)
        end
    end

    return keypoints[#keypoints].Value
end

local function sampleTransparency(sequence: NumberSequence, t: number): number
    local keypoints = sequence.Keypoints

    if t <= keypoints[1].Time then
        return keypoints[1].Value
    end

    if t >= keypoints[#keypoints].Time then
        return keypoints[#keypoints].Value
    end

    for i = 1, #keypoints - 1 do
        local a = keypoints[i]
        local b = keypoints[i + 1]

        if t >= a.Time and t <= b.Time then
            local alpha = (t - a.Time) / (b.Time - a.Time)
            return a.Value + (b.Value - a.Value) * alpha
        end
    end

    return keypoints[#keypoints].Value
end

function module.Initialize()
    local connection = CollectionService:GetInstanceAddedSignal("ScrollGradient"):Connect(function(instance: BasePart)
        if not instance:IsA("BasePart") then
            warn(`Unable to apply {script.Name} to {instance}!`)
            return
        end

        if connected[instance] then
            return
        end
        connected[instance] = true

        local gradient = instance:FindFirstChildOfClass("UIGradient", true)
        if not gradient then
            return
        end

        local scrollSpeed = instance:GetAttribute("ScrollSpeed") or 1
        local elapsed = 0

        local connection
        connection = RunService.RenderStepped:Connect(function(dt)
            if not instance or not instance.Parent then
                connection:Disconnect()
                connection = nil
                return
            end

            elapsed += dt

            local t = (elapsed * scrollSpeed) % 1
            local color = sampleColor(gradient.Color, t)
            local transparency = sampleTransparency(gradient.Transparency, t)

            instance.Color = color
            instance.Transparency = transparency
        end)

        instance.Destroying:Once(function()
            if connection then
                connection:Disconnect()
                connection = nil
            end
            connected[instance] = nil
        end)
    end)

    return connection
end

return module
