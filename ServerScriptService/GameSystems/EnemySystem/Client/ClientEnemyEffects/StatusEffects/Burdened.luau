local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local OtherVFX = Assets:WaitForChild("VisualEffects"):WaitForChild("OtherVFX")

-- Vampires and ghouls hold the enemy from beneath the track: its animations stop, and the
-- OtherVFX.Burdened model (hands rising from the ground) is welded under it when it
-- exists
local StatusEffect = {}
local Maids = {}

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
    end
    local maid = Maids[model]

    local animator = Utils:FindAnimator(model)
    if animator then
        local resetList = {}
        for _, animation: AnimationTrack in animator:GetPlayingAnimationTracks() do
            resetList[animation] = animation.Speed
            animation:AdjustSpeed(0)
        end
        maid:Add(function()
            for animation, oldSpeed in resetList do
                animation:AdjustSpeed(oldSpeed)
            end
        end)
    end

    local template = OtherVFX:FindFirstChild("Burdened")
    local rootPart = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
    if template and template:IsA("PVInstance") and rootPart then
        local effect = template:Clone()
        local _, size = model:GetBoundingBox()
        effect:PivotTo(rootPart.CFrame * CFrame.new(0, -size.Y / 2, 0))

        for _, part in effect:GetDescendants() do
            if not part:IsA("BasePart") then
                continue
            end
            part.Anchored = false
            part.CanCollide = false
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = part
            weld.Part1 = rootPart
            weld.Parent = part
        end

        effect.Parent = model
        maid:Add(effect)
    end
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
