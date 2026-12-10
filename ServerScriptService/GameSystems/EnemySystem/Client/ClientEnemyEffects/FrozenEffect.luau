local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Utils = require(Shared:WaitForChild("Utils"))

-- One animation hold handles ordinary freezes and Concert, so overlapping effects cannot
-- restore a paused speed or release each other's animation hold.
return function(enemyModel, replica)
    local maid = Maid.new()
    local animator = Utils:FindAnimator(enemyModel)
    if not animator then
        return
    end
    local savedSpeeds = {}
    local danceTrack
    local attemptedAnimation
    local destroyed = false
    local humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
    local isR6 = if humanoid then humanoid.RigType == Enum.HumanoidRigType.R6 else true
    for _, name in { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
        local part = enemyModel:FindFirstChild(name)
        if not part or not part:IsA("BasePart") then
            isR6 = false
            break
        end
    end

    local function stopDance()
        if danceTrack then
            danceTrack:Stop(0)
            danceTrack:Destroy()
            danceTrack = nil
        end
    end

    local function restore()
        for track, speed in savedSpeeds do
            pcall(function()
                if track.IsPlaying then
                    track:AdjustSpeed(speed)
                end
            end)
        end
        table.clear(savedSpeeds)
    end

    local function holdAnimations()
        for _, track in animator:GetPlayingAnimationTracks() do
            if track ~= danceTrack then
                if savedSpeeds[track] == nil or track.Speed ~= 0 then
                    savedSpeeds[track] = track.Speed
                end
                track:AdjustSpeed(0)
            end
        end
    end

    local function update()
        if destroyed then
            return
        end
        local data = replica.Data
        if not enemyModel.Parent or not data or (data.Health and data.Health <= 0) then
            maid:Destroy()
            return
        end
        local concert = data.SoulFurnaceConcert
        if concert and isR6 then
            if attemptedAnimation ~= concert.AnimationId then
                stopDance()
                attemptedAnimation = concert.AnimationId
                local animation = Instance.new("Animation")
                animation.AnimationId = concert.AnimationId
                local ok, track = pcall(animator.LoadAnimation, animator, animation)
                animation:Destroy()
                if ok then
                    danceTrack = track
                    danceTrack.Priority = Enum.AnimationPriority.Action4
                    danceTrack.Looped = true
                    danceTrack:Play(0.1, 1, concert.Speed or 0)
                end
            end
            if danceTrack then
                danceTrack:AdjustSpeed(concert.Speed or 0)
            end
        else
            stopDance()
            attemptedAnimation = nil
        end
        if data.Frozen or concert then
            holdAnimations()
            if not maid.Hold then
                maid.Hold = RunService.PreAnimation:Connect(holdAnimations)
            end
        else
            maid.Hold = nil
            restore()
        end
    end

    maid:GiveTask(function()
        if destroyed then
            return
        end
        destroyed = true
        stopDance()
        restore()
    end)
    maid:GiveTask(replica:OnSet({ "Frozen" }, update))
    maid:GiveTask(replica:OnSet({ "SoulFurnaceConcert" }, update))
    maid:GiveTask(replica:OnSet({ "Health" }, update))
    maid:GiveTask(enemyModel.Destroying:Connect(function()
        maid:Destroy()
    end))
    -- OnSet connections are replica-owned too; an idempotent destroy covers streamed
    -- model replacements, death and leaving the match.
    replica.Maid:Add(maid)
    update()
end
