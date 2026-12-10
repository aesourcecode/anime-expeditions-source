-- Inspect the same parts, effects, and animations used by ClientCosmeticSystem. A catalog
-- value stores three availability bits per normal/shiny model, never the models.
local UnitCosmeticMounts = require(script.Parent.UnitCosmeticMounts)
local Availability = {}
local FLAGS = { Model = 1, VFX = 2, Aura = 2, Animation = 4 }

local function hasTransparency(sequence: NumberSequence): boolean
    for _, keypoint in sequence.Keypoints do
        if keypoint.Value < 1 then
            return true
        end
    end
    return false
end

local function hasEffect(instance: Instance): boolean
    if instance:IsA("ParticleEmitter") then
        return instance.Enabled
            and instance.Rate > 0
            and instance.Texture ~= ""
            and hasTransparency(instance.Transparency)
    elseif instance:IsA("Beam") or instance:IsA("Trail") then
        return instance.Enabled and hasTransparency(instance.Transparency)
    elseif instance:IsA("Light") then
        return instance.Enabled and instance.Brightness > 0
    end
    return false
end

function Availability.InspectModel(model: Instance?): number
    if not model or not model:IsA("Model") then
        return 0
    end
    local hasModel, hasAura = false, false
    for _, root in model:GetChildren() do
        local instances = root:GetDescendants()
        table.insert(instances, root)
        for _, instance in instances do
            local parent: Instance? = instance
            local ignored, removed = false, false
            while parent and parent ~= model do
                ignored = ignored or parent:HasTag("IGNORE_MODEL_VFX")
                removed = removed or parent:IsA("LuaSourceContainer") or parent:IsA("Humanoid")
                parent = parent.Parent
            end
            if removed then
                continue
            end
            local visiblePart = (instance:IsA("BasePart") or instance:IsA("Decal")) and instance.Transparency < 1
            if visiblePart and (root:HasTag("COSMETIC_MODEL") or instance:HasTag("COSMETIC_MODEL")) then
                hasModel = true
            end
            if not ignored and ((visiblePart and root:HasTag("COSMETIC_VFX")) or hasEffect(instance)) then
                hasAura = true
            end
        end
    end
    local hasAnimation = false
    local animations = model:FindFirstChild("Animations")
    if animations and not model:HasTag("IGNORE_ANIMATION_COSMETIC") then
        for _, name in { "CosmeticIdle", "Idle", "CosmeticRun", "CosmeticSprint", "Sprint" } do
            local animation = animations:FindFirstChild(name)
            if
                animation
                and animation:IsA("Animation")
                and not animation:HasTag("IGNORE_ANIMATION_COSMETIC")
                and animation.AnimationId ~= ""
                and animation.AnimationId ~= "rbxassetid://0"
            then
                hasAnimation = true
                break
            end
        end
    end
    return (if hasModel then 1 else 0) + (if hasAura then 2 else 0) + (if hasAnimation then 4 else 0)
end

function Availability.InspectAsset(asset: Instance, assetName: string): number
    local normal = asset:FindFirstChild(assetName) or asset:FindFirstChild("Model") or asset
    local shiny = asset:FindFirstChild("Shiny") or normal
    local normalMask = Availability.InspectModel(normal)
    local shinyMask = Availability.InspectModel(shiny)
    if UnitCosmeticMounts.Get(assetName) then
        normalMask = bit32.bor(normalMask, FLAGS.Model)
        shinyMask = bit32.bor(shinyMask, FLAGS.Model)
    end
    return normalMask + bit32.lshift(shinyMask, 3)
end

function Availability.Variant(catalogValue: number?, shiny: boolean?): number?
    if catalogValue == nil then
        return nil
    end
    return bit32.band(bit32.rshift(catalogValue, if shiny then 3 else 0), 7)
end

function Availability.Has(mask: number?, cosmeticType: string): boolean
    local flag = FLAGS[cosmeticType]
    return mask ~= nil and flag ~= nil and bit32.band(mask, flag) ~= 0
end

return Availability
