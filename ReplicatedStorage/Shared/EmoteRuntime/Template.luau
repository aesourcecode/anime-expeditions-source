-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Types)

-- Copy into Definitions, name it after its asset (e.g. WaveEmote), and edit Play. Add the
-- asset to the existing asset/inventory lists as usual; preview registration is
-- automatic. For partner emotes set MultiplePlayersRequired, Duration, and WaitIndex,
-- then branch on context.Role. Paired actor/prop tracks: load with LoadOnly = true, then
-- context:PlayTogether { actor, prop }. PlayTogether waits for decoding and starts the
-- tracks together; never call track:Play directly. Intro -> idle: load both with LoadOnly =
-- true, then context:PlaySequence { { intro }, { idle } }. Each phase is a group of
-- tracks; its first track finishing starts the next phase without a neutral gap. OnEnded
-- is for cleanup after the fade-out, not for chaining animations. Use HoldLastFrame =
-- true for props that should stay at their finishing pose until cleanup. Use
-- context:Billboard(gui, part, offset) for attached UI; it handles gameplay and preview
-- coordinates. context:PlaySound uses the player's SFX volume and stops automatically
-- when the emote closes.
local Emote: Types.Definition = {
    Information = { MovementCancel = true },
    Play = function(context: Types.Context)
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { Looped = true })
        -- context:PlaySound(context:Sound "Sounds/Sound", true) local prop =
        -- context:Clone(context:Model "Meshes/Prop") context:Attach(prop, context.Root,
        -- CFrame.new(0, 0, -2)) context:Delay(1, function() ... end) cancels
        -- automatically when stopped.
    end
}
return Emote
