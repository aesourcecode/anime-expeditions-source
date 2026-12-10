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
        Duration = 2.5,
        WaitIndex = 3
    },
    Play = function(context: Types.Context)
        if context.Role == context.Information.WaitIndex then
            context:PlayAnimation(context.Character, context:Animation("Animations/Wait"), { Looped = true })
            return
        end
        context:DisableMovement()
        local opponent = context:GetParticipant(if context.Role == 1 then 2 else 1)
        if opponent and context.IsLocal then
            context:Face(opponent)
        end
        local results = { "Rock", "Paper", "Scissors" }
        local result = results[Random.new(context.Seed + context.Role - 1):NextInteger(1, #results)]
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"))
        for index = 0, 2 do
            context:Delay(index * 0.3, function()
                context:PlaySound(context:Sound("Sounds/Sound"))
            end)
        end
        context:Delay(0.9, function()
            local billboard = context:Clone(context:Asset("Assets/BillboardGui"))
            assert(billboard:IsA("BillboardGui"))
            local label = billboard:FindFirstChildWhichIsA("TextLabel")
            if label then
                label.Text = result
            end
            billboard.Enabled = true
            billboard.Adornee = context.Root
            billboard.Parent = context:GuiParent()
            context:Delay(2, function()
                billboard:Destroy()
            end)
        end)
    end
}
return Emote
