local RunService = game:GetService("RunService")

local Pose = {}

function Pose.new(
    character: Model,
    model: Model,
    root: BasePart,
    presentation,
    fallbackIdle: Animation?,
    cosmeticsEnabled: boolean
)
    local controller = model:FindFirstChildOfClass("Humanoid") or Instance.new("AnimationController", model)
    local animator = Instance.new("Animator")
    animator.PreferLodEnabled = false
    animator.Parent = controller

    local pose = { CFrames = {} }
    local tracks = {}
    local traversal = {}
    local connections = {}
    local idleTrack: AnimationTrack?
    local idleAnimation: Animation?
    local idleChanged: RBXScriptConnection?
    local idleId: string?
    local refreshTask: thread?
    local alive = true

    -- Animate owns the equipped cosmetic idle. Never copy its movement tracks.
    local function refreshIdle()
        if refreshTask and refreshTask ~= coroutine.running() then
            task.cancel(refreshTask)
        end
        refreshTask = nil
        if not alive then
            return
        end
        local animate = cosmeticsEnabled and character:FindFirstChild("Animate")
        local idle = animate and animate:FindFirstChild("idle")
        local animation = idle and idle:FindFirstChild("Animation1")
        if not animation or not animation:IsA("Animation") or animation.AnimationId == "" then
            animation = fallbackIdle
        end
        if idleAnimation ~= animation then
            if idleChanged then
                idleChanged:Disconnect()
            end
            idleAnimation = animation
            idleChanged = animation and animation:GetPropertyChangedSignal("AnimationId"):Connect(refreshIdle)
        end
        local animationId = animation and animation.AnimationId
        if idleId == animationId then
            return
        end
        idleId = animationId
        if idleTrack then
            idleTrack:Stop(0)
            idleTrack:Destroy()
            idleTrack = nil
        end
        if animation then
            idleTrack = animator:LoadAnimation(animation)
            idleTrack.Priority = Enum.AnimationPriority.Idle
            idleTrack.Looped = true
            idleTrack:Play(0)
        end
    end

    local function idleHierarchyChanged(instance: Instance)
        if instance.Name ~= "Animate" and instance.Name ~= "idle" and instance.Name ~= "Animation1" then
            return
        end
        if not refreshTask then
            refreshTask = task.defer(refreshIdle)
        end
    end

    function pose:SetCosmeticsEnabled(enabled: boolean)
        cosmeticsEnabled = enabled
        refreshIdle()
    end

    function pose:UpdateAnimations(deltaTime: number)
        -- The emote context explicitly registers these tracks. Priority alone would also
        -- admit dashes, attacks and other gameplay actions.
        for source in presentation.Tracks do
            local track = tracks[source]
            if not track then
                track = animator:LoadAnimation(source.Animation)
                tracks[source] = track
            end
            track.Priority = source.Priority
            track.Looped = source.Looped
            if source.IsPlaying then
                if not track.IsPlaying then
                    track:Play(0, source.WeightCurrent, source.Speed)
                end
                track:AdjustWeight(source.WeightCurrent, 0)
                track:AdjustSpeed(source.Speed)
                if track.Length > 0 then
                    track.TimePosition = source.TimePosition
                end
            elseif track.IsPlaying then
                track:Stop(0)
            end
        end
        for source, track in tracks do
            if not presentation.Tracks[source] then
                track:Stop(0)
                track:Destroy()
                tracks[source] = nil
            end
        end
        if not RunService:IsRunning() then
            animator:StepAnimations(math.min(deltaTime, 0.1))
        end
    end

    function pose:OwnsBone(bone: Bone): boolean
        local part = bone:FindFirstAncestorWhichIsA("BasePart")
        return part ~= nil and part.Parent == character
    end

    function pose:Rebuild(records)
        table.clear(traversal)
        local adjacency = {}
        for source, record in records do
            if record.World or not (source:IsA("JointInstance") or source:IsA("WeldConstraint")) then
                continue
            end
            local part0, part1 = source.Part0, source.Part1
            if not source.Enabled or not records[part0] or not records[part1] then
                continue
            end
            local data = {
                Source = source,
                Clone = record.Clone,
                Motor = source:IsA("Motor6D"),
                Local = part0.Parent == character and part1.Parent == character,
                Offset = if source:IsA("WeldConstraint") then part0.CFrame:ToObjectSpace(part1.CFrame) else nil
            }
            adjacency[part0] = adjacency[part0] or {}
            adjacency[part1] = adjacency[part1] or {}
            table.insert(adjacency[part0], { From = part0, To = part1, Data = data, Forward = true })
            table.insert(adjacency[part1], { From = part1, To = part0, Data = data, Forward = false })
        end

        -- Only the assembly attached to the avatar uses the independent pose. Detached
        -- emote props and viewport actors keep their live presentation.
        local visited = { [root] = true }
        local queue = { root }
        local index = 1
        while index <= #queue do
            for _, edge in adjacency[queue[index]] or {} do
                if not visited[edge.To] then
                    visited[edge.To] = true
                    table.insert(traversal, edge)
                    table.insert(queue, edge.To)
                end
            end
            index += 1
        end
    end

    function pose:Resolve(cframe: CFrame)
        local cframes = self.CFrames
        table.clear(cframes)
        cframes[root] = cframe
        for _, edge in traversal do
            local data = edge.Data
            local offset: CFrame? = data.Offset
            if not offset then
                -- Weld constraints already have an offset; only joints reach this branch.
                const joint = data.Clone :: JointInstance
                local transform: CFrame = CFrame.identity
                if data.Motor then
                    const motor = joint :: Motor6D
                    transform = if data.Local then motor.Transform else (data.Source :: Motor6D).Transform
                    if not data.Local and motor.Transform ~= transform then
                        motor.Transform = transform
                    end
                end
                offset = joint.C0 * transform * joint.C1:Inverse()
            end
            cframes[edge.To] = cframes[edge.From] * (if edge.Forward then offset else offset:Inverse())
        end
    end

    function pose:Destroy()
        if not alive then
            return
        end
        alive = false
        if refreshTask then
            task.cancel(refreshTask)
        end
        if idleChanged then
            idleChanged:Disconnect()
        end
        for _, connection in connections do
            connection:Disconnect()
        end
        if idleTrack then
            idleTrack:Stop(0)
            idleTrack:Destroy()
        end
        for _, track in tracks do
            track:Stop(0)
            track:Destroy()
        end
        animator:Destroy()
        table.clear(tracks)
        table.clear(traversal)
        table.clear(self.CFrames)
    end

    table.insert(connections, character.DescendantAdded:Connect(idleHierarchyChanged))
    table.insert(connections, character.DescendantRemoving:Connect(idleHierarchyChanged))
    local success, message = pcall(refreshIdle)
    if not success then
        pose:Destroy()
        error(message, 2)
    end
    return pose
end

return Pose
