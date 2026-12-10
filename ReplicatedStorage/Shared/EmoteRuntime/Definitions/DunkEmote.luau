-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Load paired tracks with LoadOnly = true, then
-- context:PlayTogether { actorTrack, propTrack }. Keep player/workspace access in the
-- context. Copy Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = {
        MovementCancel = true,
        MultiplePlayersRequired = 2,
        Duration = 4,
        WaitIndex = 3
    },
    Play = function(context: Types.Context)
        local waiting = context.Role == context.Information.WaitIndex
        local result = if Random.new(context.Seed):NextInteger(1, 2) == 1 then "Dunk" else "Block"
        if not waiting then
            context:DisableMovement()
        end
        if context.Role == 2 then
            local opponent = context:GetParticipant(1)
            local target = opponent and opponent:FindFirstChild("HumanoidRootPart")
            if context.IsLocal and target and target:IsA("BasePart") then
                context:SetCFrame(target.CFrame * context:Offset(CFrame.new(0, 0, -2)))
            end
            context:PlayAnimation(context.Character, context:Animation(`Animations/Defense/{result}`))
            return
        end
        local ball = context:Attach(context:Clone(context:Model("Ball")), context.Root, CFrame.new(2, -2, -2))
        if not waiting then
            context:Attach(
                context:Clone(context:Model("Hoop")),
                context.Root,
                CFrame.new(0, 5, -8.5) * CFrame.Angles(0, math.rad(-85), 0)
            )
        end
        local name = if waiting then "Idle" else result
        local actorTrack = context:PlayAnimation(context.Character, context:Animation(`Animations/Attack/{name}`), {
            Looped = waiting,
            LoadOnly = true
        })
        local ballTrack = context:PlayAnimation(ball, context:Animation(`Animations/Ball/{name}`), {
            Looped = waiting,
            LoadOnly = true,
            HoldLastFrame = not waiting
        })
        context:PlayTogether({ actorTrack, ballTrack })
    end
}
return Emote
