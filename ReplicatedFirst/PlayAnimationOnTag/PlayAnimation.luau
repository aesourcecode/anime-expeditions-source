local CollectionService = game:GetService("CollectionService")

local module = {}

local function playAnimation(instance: Model)
    local Humanoid = instance:FindFirstChildOfClass("Humanoid") or instance:FindFirstChildOfClass("AnimationController")
    if not Humanoid then
        return
    end

    local Animator = Humanoid:FindFirstChildOfClass("Animator") or Humanoid
    local Animation = instance:FindFirstChildOfClass("Animation")
    if not Animation or not Animator then
        return
    end

    local Track: AnimationTrack = Animator:LoadAnimation(Animation)
    Track.Priority = Enum.AnimationPriority.Idle
    Track:Play()
end

function module.Initialize()
    local connection = CollectionService:GetInstanceAddedSignal("PlayAnimation"):Connect(function(instance)
        playAnimation(instance)
    end)

    for _, instance in CollectionService:GetTagged("PlayAnimation") do
        playAnimation(instance)
    end

    return connection
end

return module
