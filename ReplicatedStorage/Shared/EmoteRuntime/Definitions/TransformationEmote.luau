-- Emote guide: Play(context) runs in gameplay and UI previews; no separate preview
-- script. Use context.Character, context:Animation/Model/Sound("asset/path"), and
-- context:GetParticipant(role). Use context helpers for animation, props, UI, and timing;
-- context:Add owns anything you create. Load paired tracks with LoadOnly = true, then
-- context:PlayTogether { actorTrack, propTrack }. Keep player/workspace access in the
-- context. Copy Template for new emotes; match the asset name.
local Types = require(script.Parent.Parent.Types)

local function attachBody(context: Types.Context, source: Model, animated: boolean): Model
    local rig = context:Clone(source)
    rig:SetAttribute("EmotePresentation", true)
    rig:ScaleTo(context.Character:GetScale())
    for _, part in rig:GetChildren() do
        if not part:IsA("BasePart") then
            continue
        end
        local anchor: BasePart? = if animated then part:FindFirstChildOfClass("Part") else part
        local target = anchor and context.Character:FindFirstChild(anchor.Name)
        if anchor and target and target:IsA("BasePart") then
            anchor.CFrame = target.CFrame
            context:Weld(target, anchor)
        end
    end
    -- Settle authored body welds before the first rendered frame, including Studio edit
    -- mode.
    for _, weld in rig:GetDescendants() do
        if weld:IsA("Weld") and weld.Part0 and weld.Part1 then
            weld.Part1.CFrame = weld.Part0.CFrame * weld.C0 * weld.C1:Inverse()
        end
    end
    rig.Parent = context.Character
    return rig
end
local Emote: Types.Definition = {
    Information = {},
    Play = function(context: Types.Context)
        local rig = attachBody(context, context:Model("Meshes/AnimRig"), true)
        local animation = rig:FindFirstChild("Animation")
        assert(animation and animation:IsA("Animation"))
        local rigTrack = context:PlayAnimation(rig, animation, { LoadOnly = true })
        local track =
            context:PlayAnimation(context.Character, context:Animation("Animations/Animation"), { LoadOnly = true })
        context:OnEnded(track, function()
            rig:Destroy()
            context:HideAvatar()
            attachBody(context, context:Model("Meshes/Rig"), false)
            -- Static body stays welded; restore Idle so cosmetic idle can drive it.
            context:ResumeIdle()
        end)
        context:PlayTogether({ rigTrack, track })
    end
}
return Emote
