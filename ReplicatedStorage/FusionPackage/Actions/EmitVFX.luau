local function toggle(toEmit: Instance, value: boolean, duration: number?, ignoreDelay: boolean?)
    if not toEmit:IsA("ParticleEmitter") and not toEmit:IsA("Beam") and not toEmit:IsA("Trail") then
        return
    end

    local emitDelay = if ignoreDelay then 0 else toEmit:GetAttribute("EmitDelay")
    local emitCount = toEmit:GetAttribute("EmitCount") or 1
    local emitDuration = toEmit:GetAttribute("EmitDuration") or 0

    return task.delay(emitDelay, function()
        toEmit.Enabled = value

        if duration then
            task.wait(emitDelay)
            toEmit.Enabled = not value
        end
    end)
end

local function emit(toEmit: Instance)
    if not toEmit:IsA("ParticleEmitter") and not toEmit:IsA("Beam") then
        return
    end

    local emitDelay = toEmit:GetAttribute("EmitDelay") or 0
    local emitCount = toEmit:GetAttribute("EmitCount") or 1
    local emitDuration = toEmit:GetAttribute("EmitDuration") or 0
    local cleanupTasks = {}

    table.insert(
        cleanupTasks,
        task.delay(emitDelay, function()
            if emitDuration > 0 then
                if toEmit:IsA("ParticleEmitter") then
                    toEmit:Emit(emitCount)
                end

                table.insert(cleanupTasks, toggle(toEmit, true, nil, true))
                task.wait(emitDuration)
                table.insert(cleanupTasks, toggle(toEmit, false, nil, true))
            elseif toEmit:IsA("ParticleEmitter") then
                toEmit:Emit(emitCount)
            end
        end)
    )
    return cleanupTasks
end

local function emitAll(parent: Instance)
    local cleanupTasks = {}

    for _, descendant in parent:GetDescendants() do
        local tasks = emit(descendant)
        if tasks then
            table.insert(cleanupTasks, tasks)
        end
    end
    return cleanupTasks
end

return emitAll
