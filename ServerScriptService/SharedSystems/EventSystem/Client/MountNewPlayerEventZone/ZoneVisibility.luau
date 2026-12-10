local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

return function(scope: Fusion.Scope, zone: Instance, isCompleted: Fusion.UsedAs<boolean>)
    local scope = Fusion.innerScope(scope, Fusion)
    local originals = {}

    local function apply(instance: Instance)
        local original = originals[instance]
        if not original then
            return
        end

        if instance:IsA("BasePart") then
            instance.LocalTransparencyModifier = if peek(isCompleted) then 1 else original.Value
        else
            instance.Enabled = original.Value and not peek(isCompleted)
            if peek(isCompleted) and instance:IsA("ParticleEmitter") then
                instance:Clear()
            end
        end
    end

    local function restore(instance: Instance)
        local original = originals[instance]
        if not original then
            return
        end
        originals[instance] = nil

        if instance:IsA("BasePart") then
            instance.LocalTransparencyModifier = original.Value
        else
            instance.Enabled = original.Value
        end
    end

    local function track(instance: Instance)
        if originals[instance] then
            return
        end

        if instance:IsA("BasePart") then
            originals[instance] = { Value = instance.LocalTransparencyModifier }
        elseif instance:IsA("ParticleEmitter") or instance:IsA("Beam") or instance:IsA("Trail") then
            originals[instance] = { Value = instance.Enabled }
        else
            return
        end
        apply(instance)
    end

    table.insert(scope, zone.DescendantAdded:Connect(track))
    table.insert(scope, zone.DescendantRemoving:Connect(restore))
    track(zone)
    for _, descendant in zone:GetDescendants() do
        track(descendant)
    end

    table.insert(
        scope,
        scope:Observer(isCompleted):onChange(function()
            for instance in originals do
                apply(instance)
            end
        end)
    )
    table.insert(scope, function()
        for instance in originals do
            restore(instance)
        end
    end)
end
