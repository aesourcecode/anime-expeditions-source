-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Keep player/workspace access in the context. Copy
-- Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local Emote: Types.Definition = {
    Information = { MovementCancel = true },
    Play = function(context: Types.Context)
        context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { Looped = true })
        context:PlaySound(context:Sound("Sounds/Sound"), true)
        local rods = context:Clone(context:Model("Meshes/Rods"))
        rods:SetAttribute("EmotePresentation", true)
        rods:ScaleTo(rods:GetScale() * context.Character:GetScale())
        for _, name in { "HandleWhite", "HandleYellow", "HandleRed" } do
            local rod = rods:FindFirstChild(name)
            if not rod or not rod:IsA("BasePart") then
                continue
            end
            local partName = rod:GetAttribute("PartName")
            if typeof(partName) ~= "string" then
                continue
            end
            local limb = context.Character:FindFirstChild(partName)
            if not limb or not limb:IsA("BasePart") then
                continue
            end
            local grip = limb:FindFirstChild((if partName == "Left Arm" then "Left" else "Right") .. "GripAttachment")
            if not grip or not grip:IsA("Attachment") then
                continue
            end
            rod.CFrame = grip.WorldCFrame
            local joint = Instance.new("Motor6D")
            joint.Name = name
            joint.Part0 = limb
            joint.Part1 = rod
            joint.C0 = grip.CFrame
            joint.Parent = rod
        end
        rods.Parent = context.Character
    end
}
return Emote
