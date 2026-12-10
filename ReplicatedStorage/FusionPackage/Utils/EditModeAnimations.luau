local RunService = game:GetService("RunService")

-- Presentation clones only. Play sessions always use Roblox's animation clock.
local entries = {}
local renderConnection
local steppedAnimators = {}

local function stopIfEmpty()
    if next(entries) == nil and renderConnection then
        renderConnection:Disconnect()
        renderConnection = nil
    end
end

local function createEntry(model: Model)
    local entry = { Owners = {}, Disabled = false }
    local connections = {}
    local anchoredParts = {}
    local animators = {}
    local joints = {}
    local traversal = {}
    local topologyDirty = true
    local disposed = false

    -- Cache the assembly topology; only animated transforms change every frame.
    local function invalidate()
        topologyDirty = true
    end

    local function register(instance)
        if instance:IsA("BasePart") then
            anchoredParts[instance] = instance.Anchored
            instance.Anchored = true
        elseif instance:IsA("Animator") then
            animators[instance] = false
        elseif instance:IsA("JointInstance") or instance:IsA("WeldConstraint") then
            local data = { Connections = {} }
            joints[instance] = data
            local function updateParts()
                if instance:IsA("WeldConstraint") and instance.Part0 and instance.Part1 then
                    data.Offset = instance.Part0.CFrame:ToObjectSpace(instance.Part1.CFrame)
                    data.Scale = model:GetScale()
                end
                invalidate()
            end
            updateParts()
            for _, property in { "Part0", "Part1" } do
                table.insert(data.Connections, instance:GetPropertyChangedSignal(property):Connect(updateParts))
            end
            table.insert(data.Connections, instance:GetPropertyChangedSignal("Enabled"):Connect(invalidate))
        end
        invalidate()
    end

    local function unregister(instance)
        local wasAnchored = anchoredParts[instance]
        if wasAnchored ~= nil then
            instance.Anchored = wasAnchored
            anchoredParts[instance] = nil
        end
        local data = joints[instance]
        if data then
            for _, connection in data.Connections do
                connection:Disconnect()
            end
        end
        animators[instance] = nil
        joints[instance] = nil
        invalidate()
    end

    local function rebuildTraversal()
        topologyDirty = false
        table.clear(traversal)
        local adjacency = {}
        for joint, data in joints do
            local part0, part1 = joint.Part0, joint.Part1
            if
                not joint.Enabled
                or not part0
                or not part1
                or not part0:IsDescendantOf(model)
                or not part1:IsDescendantOf(model)
            then
                continue
            end
            adjacency[part0] = adjacency[part0] or {}
            adjacency[part1] = adjacency[part1] or {}
            table.insert(adjacency[part0], { From = part0, To = part1, Joint = joint, Data = data, Forward = true })
            table.insert(adjacency[part1], { From = part1, To = part0, Joint = joint, Data = data, Forward = false })
        end
        local visited = {}
        local function visit(root)
            if not root or visited[root] then
                return
            end
            visited[root] = true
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
        visit(model.PrimaryPart)
        -- A mounted preview may contain a second, disconnected animated rig.
        for _, descendant in model:GetDescendants() do
            if descendant:IsA("Model") then
                visit(descendant.PrimaryPart)
            end
        end
        for joint in joints do
            visit(joint.Part0)
        end
    end

    local function resolveAttachments()
        if topologyDirty then
            rebuildTraversal()
        end
        local scale = model:GetScale()
        for _, edge in traversal do
            local joint = edge.Joint
            local offset
            if joint:IsA("WeldConstraint") then
                local original = edge.Data.Offset
                if not original then
                    continue
                end
                offset = original.Rotation + original.Position * (scale / edge.Data.Scale)
            else
                local transform = if joint:IsA("Motor6D") then joint.Transform else CFrame.identity
                offset = joint.C0 * transform * joint.C1:Inverse()
            end
            edge.To.CFrame = edge.From.CFrame * (if edge.Forward then offset else offset:Inverse())
        end
    end

    function entry.Step(deltaTime)
        if entry.Disabled or not model:IsDescendantOf(game) then
            return
        end
        local active = false
        for _, isActive in entry.Owners do
            if isActive == true or isActive() then
                active = true
                break
            end
        end
        if not active then
            return
        end
        local needsPose = false
        for animator, hadTracks in animators do
            local hasTracks = #animator:GetPlayingAnimationTracks() > 0
            animators[animator] = hasTracks
            if not hasTracks and not hadTracks then
                continue
            end
            needsPose = true
            if not steppedAnimators[animator] then
                steppedAnimators[animator] = true
                -- One final zero step clears the pose after a track stops.
                animator:StepAnimations(if hasTracks then deltaTime else 0)
            end
        end
        if needsPose then
            resolveAttachments()
        end
    end

    function entry.Dispose()
        if disposed then
            return
        end
        disposed = true
        entries[model] = nil
        for _, connection in connections do
            connection:Disconnect()
        end
        for joint in joints do
            unregister(joint)
        end
        for part, wasAnchored in anchoredParts do
            part.Anchored = wasAnchored
        end
        table.clear(entry.Owners)
        stopIfEmpty()
    end

    for _, descendant in model:GetDescendants() do
        register(descendant)
    end
    table.insert(connections, model.DescendantAdded:Connect(register))
    table.insert(connections, model.DescendantRemoving:Connect(unregister))
    table.insert(connections, model:GetPropertyChangedSignal("PrimaryPart"):Connect(invalidate))
    table.insert(connections, model.Destroying:Connect(entry.Dispose))
    return entry
end

return function(scope, model: Model, isActive: (() -> boolean)?)
    if RunService:IsRunning() then
        return
    end
    local entry = entries[model]
    if not entry then
        entry = createEntry(model)
        entries[model] = entry
    end
    local owner = {}
    entry.Owners[owner] = isActive or true
    table.insert(scope, function()
        entry.Owners[owner] = nil
        if next(entry.Owners) == nil then
            entry.Dispose()
        end
    end)

    if not renderConnection then
        renderConnection = RunService.PreRender:Connect(function(deltaTime)
            if RunService:IsRunning() then
                return
            end
            table.clear(steppedAnimators)
            debug.profilebegin("UILabsAnimations")
            for _, current in entries do
                local success, message = pcall(current.Step, math.min(deltaTime, 0.1))
                if not success then
                    current.Disabled = true
                    warn(`UI preview animation failed (requires plugin permissions): {message}`)
                end
            end
            debug.profileend()
        end)
    end
end
