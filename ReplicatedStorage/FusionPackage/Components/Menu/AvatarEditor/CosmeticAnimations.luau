local CosmeticAnimations = {}

export type Rig = {
    Model: Model,
    Animator: Animator,
    Animation: Animation
}

-- Capture the native PlayAnimation contract before preview sanitization removes tags.
function CosmeticAnimations.Prepare(model: Model): { Rig }
    local rigs = {}
    for _, instance in { model, table.unpack(model:GetDescendants()) } do
        if not instance:IsA("Model") or not instance:HasTag("PlayAnimation") then
            continue
        end
        local controller = instance:FindFirstChildOfClass("Humanoid")
            or instance:FindFirstChildOfClass("AnimationController")
        local animation = instance:FindFirstChildOfClass("Animation")
        if not controller or not animation then
            continue
        end

        -- Cosmetic sub-rigs need an Animator, but no second character state machine.
        if controller:IsA("Humanoid") then
            local replacement = Instance.new("AnimationController")
            replacement.Name = controller.Name
            local animator = controller:FindFirstChildOfClass("Animator")
            if animator then
                animator.Parent = replacement
            end
            replacement.Parent = instance
            controller:Destroy()
            controller = replacement
        end
        local animator = controller:FindFirstChildOfClass("Animator")
        if not animator then
            animator = Instance.new("Animator")
            animator.Parent = controller
        end
        table.insert(rigs, { Model = instance, Animator = animator, Animation = animation })
    end
    return rigs
end

function CosmeticAnimations.Play(model: Model, rigs: { Rig })
    if #rigs == 0 then
        return
    end
    local tracks: { AnimationTrack } = {}
    local active = false
    local alive = true
    local connections: { RBXScriptConnection } = {}

    local function stop()
        active = false
        for _, track in tracks do
            track:Stop(0)
            track:Destroy()
        end
        table.clear(tracks)
    end
    local function sync()
        if not alive then
            return
        end
        local world = model:FindFirstAncestorWhichIsA("WorldModel")
        local mounted = model:IsDescendantOf(workspace) or (world ~= nil and world:IsDescendantOf(game))
        if mounted == active then
            return
        end
        stop()
        if not mounted then
            return
        end
        active = true
        for _, rig in rigs do
            if not rig.Animator:IsDescendantOf(model) or not rig.Animation:IsDescendantOf(model) then
                continue
            end
            local success, result = pcall(function()
                return rig.Animator:LoadAnimation(rig.Animation)
            end)
            if success then
                -- Keep the asset's authored looping behavior, just like
                -- PlayAnimationOnTag.
                result.Priority = Enum.AnimationPriority.Idle
                result:Play()
                table.insert(tracks, result)
            else
                warn("Cosmetic preview animation failed for " .. rig.Model.Name .. ": " .. tostring(result))
            end
        end
    end
    table.insert(connections, model.AncestryChanged:Connect(sync))
    table.insert(
        connections,
        model.Destroying:Connect(function()
            alive = false
            for _, connection in connections do
                connection:Disconnect()
            end
            stop()
        end)
    )
    sync()
end

return CosmeticAnimations
