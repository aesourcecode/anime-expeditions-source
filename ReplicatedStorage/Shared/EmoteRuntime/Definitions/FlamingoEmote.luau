-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Load intro/idle tracks with LoadOnly = true, then
-- PlaySequence { { introTracks }, { idleTracks } }. Keep player/workspace access in the
-- context. Copy Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = { MovementCancel = true },
    Play = function(context: Types.Context)
        local prop = context:Clone(context:Model("Props/Flamingo-AE_rig"))
        prop.Name = "FlamingoProp"
        local torus = prop:FindFirstChild("Torus")
        assert(torus and torus:IsA("BasePart"))
        prop.PrimaryPart = torus
        context:Attach(prop, context.Root, CFrame.new(0.13, -1.63, 0), true)
        local pullOut = {
            context:PlayAnimation(prop, context:Animation("PropAnimations/PullOut"), { LoadOnly = true })
        }
        local sit = {
            context:PlayAnimation(prop, context:Animation("PropAnimations/Sit"), { Looped = true, LoadOnly = true })
        }
        if context.IsLocal then
            table.insert(
                pullOut,
                context:PlayAnimation(context.Character, context:Animation("Animations/PullOut"), { LoadOnly = true })
            )
            table.insert(
                sit,
                context:PlayAnimation(context.Character, context:Animation("Animations/Sit"), {
                    Looped = true,
                    LoadOnly = true
                })
            )
        end
        context:PlaySequence({ pullOut, sit })
    end
}
return Emote
