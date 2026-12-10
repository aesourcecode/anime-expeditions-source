-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = {
        -- MovementCancel = true,
    },
    Play = function(context: Types.Context)
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { Looped = true })
        context:PlaySound(context:Sound("Sounds/Sound"), true)
    end
}
return Emote
