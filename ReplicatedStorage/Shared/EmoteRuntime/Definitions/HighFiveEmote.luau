-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = {
        MovementCancel = true,
        MultiplePlayersRequired = 2,
        Duration = 1.8,
        WaitIndex = 3
    },
    Play = function(context: Types.Context)
        if context.Role == context.Information.WaitIndex then
            context:PlayAnimation(context.Character, context:Animation("Animations/Wait"), { Looped = true })
            return
        end
        context:DisableMovement()
        local friend = context:GetParticipant(if context.Role == 1 then 2 else 1)
        if friend and context.IsLocal and context.Role == 1 then
            local friendRoot = friend:FindFirstChild("HumanoidRootPart")
            if friendRoot and friendRoot:IsA("BasePart") then
                local friendCF = friendRoot.CFrame
                local finalPosition = (friendCF * context:Offset(CFrame.new(1.9, 0, -3.6))).Position
                local start = context.Root.CFrame
                local destination = CFrame.new(finalPosition) * start.Rotation
                local began = os.clock()
                while context:IsAlive() and os.clock() - began < 0.18 do
                    local alpha = math.sin(math.clamp((os.clock() - began) / 0.18, 0, 1) * math.pi / 2)
                    context:SetCFrame(start:Lerp(destination, alpha))
                    task.wait()
                end
                context:SetCFrame(destination)
                context:Face(friend, 35)
            end
        else
            task.wait(0.19)
        end
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"))
    end
}
return Emote
