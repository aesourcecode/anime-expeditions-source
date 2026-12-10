-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local function label(context: Types.Context, limbName: string, text: string): BillboardGui
    local limb = context.Character:FindFirstChild(limbName)
    assert(limb and limb:IsA("BasePart"))
    local attachment = Instance.new("Attachment")
    attachment.CFrame = context:Offset(CFrame.new(0, -1, 0))
    attachment.Parent = limb
    context:Add(attachment)
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.fromScale(1, 1)
    billboard.SizeOffset = Vector2.new(0, 1)
    billboard.Enabled = false
    billboard.Adornee = attachment
    billboard.Parent = context:GuiParent()
    context:Add(billboard)
    local textLabel = Instance.new("TextLabel")
    textLabel.BackgroundTransparency = 1
    textLabel.Size = UDim2.fromScale(1, 1)
    textLabel.TextScaled = true
    textLabel.TextColor3 = Color3.new(1, 1, 1)
    textLabel.TextStrokeTransparency = 0
    textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    textLabel.Text = text
    textLabel.Parent = billboard
    return billboard
end
local Emote: Types.Definition = {
    Information = { MovementCancel = true },
    Play = function(context: Types.Context)
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { Looped = true })
        context:PlaySound(context:Sound("Sounds/Sound"), true)
        local six = label(context, "Right Arm", "6")
        local seven = label(context, "Left Arm", "7")
        local state = false
        while context:IsAlive() do
            six.Enabled = state
            seven.Enabled = not state
            state = not state
            task.wait(0.15)
        end
    end
}
return Emote
