-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Load intro/idle tracks with LoadOnly = true, then
-- PlaySequence { { intro }, { idle } }. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = { MovementCancel = true },
    Play = function(context: Types.Context)
        context:PlaySound(context:Sound("Sounds/Sound"), true)
        if not context.IsLocal then
            return
        end
        local intro =
            context:PlayAnimation(context.Character, context:Animation("Animations/Start"), { LoadOnly = true })
        local idle = context:PlayAnimation(context.Character, context:Animation("Animations/Loop"), {
            Looped = true,
            LoadOnly = true
        })
        context:PlaySequence({ { intro }, { idle } })
    end
}
return Emote
