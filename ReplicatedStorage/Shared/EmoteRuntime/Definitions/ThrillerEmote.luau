local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = {
        MovementCancel = true
    },
    Play = function(context: Types.Context)
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { Looped = true })
        context:PlaySound(context:Sound("Sounds/Sound"), true)
    end
}

return Emote
