-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local RunService = game:GetService("RunService")
local SYNC_RADIUS = 20
local Emote: Types.Definition = {
    Information = { MovementCancel = true },
    Play = function(context: Types.Context)
        local character = context.Character
        local animationTrack =
            context:PlayAnimation(character, context:Animation("Animations/Animation"), { Looped = true })
        local sound = context:PlaySound(context:Sound("Sounds/Sound"), true)
        if not context.IsLocal then
            return
        end

        context:Connect(RunService.Heartbeat, function()
            if not animationTrack.IsPlaying then
                return
            end

            local root = character:FindFirstChild("HumanoidRootPart")
            if not root or not root:IsA("BasePart") then
                return
            end

            local nearestOffset = nil
            local nearestDist = math.huge

            for _, otherPlayer in context:GetNearbyActors() do
                if otherPlayer.Character == character or otherPlayer.UserId < context.UserId then
                    continue
                end

                local otherChar = otherPlayer.Character
                local otherRoot = otherChar and otherChar:FindFirstChild("HumanoidRootPart")
                if not otherRoot or not otherRoot:IsA("BasePart") then
                    continue
                end

                local dist = (root.Position - otherRoot.Position).Magnitude
                if dist > SYNC_RADIUS then
                    continue
                end

                local otherHumanoid = otherChar:FindFirstChildOfClass("Humanoid")
                local otherAnimator = otherHumanoid and otherHumanoid:FindFirstChildOfClass("Animator")
                if not otherAnimator then
                    continue
                end

                for _, track in otherAnimator:GetPlayingAnimationTracks() do
                    if
                        track.Animation
                        and animationTrack.Animation
                        and track.Animation.AnimationId == animationTrack.Animation.AnimationId
                    then
                        if dist < nearestDist then
                            nearestDist = dist
                            nearestOffset = track.TimePosition
                        end
                    end
                end
            end

            if nearestOffset then
                local length = animationTrack.Length
                if length <= 0 then
                    return
                end

                local diff = (nearestOffset - animationTrack.TimePosition + length) % length
                if diff > length / 2 then
                    diff = diff - length
                end

                if math.abs(diff) > 0.1 then
                    animationTrack.TimePosition = nearestOffset

                    if sound and sound.IsPlaying and sound.TimeLength > 0 then
                        local soundRatio = sound.TimeLength / length
                        sound.TimePosition = math.clamp(nearestOffset * soundRatio, 0, sound.TimeLength - 0.01)
                    end
                end
            end
        end)
    end
}
return Emote
