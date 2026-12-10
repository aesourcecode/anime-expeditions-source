local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = {
        Grounded = true,
        MovementCancel = true,
        IgnoreFollowers = true
    },
    Play = function(context: Types.Context)
        context:Attach(context:Clone(context:Model("Meshes/Cloud")), context.Root)
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { Looped = true })
    end
}

return Emote
