local TimeManager = {}

function TimeManager.wait(self, ...)
    task.wait(...)
end

function TimeManager.Toggle(self, part: any, value: boolean, duration: number?, ignoreDelay: boolean?): BasePart | Model
    local emitList = part:GetDescendants()
    table.insert(emitList, part)

    for _, any: ParticleEmitter in emitList do
        if any:IsA("ParticleEmitter") or any:IsA("Beam") or any:IsA("Trail") then
            local emitDelay = any:GetAttribute("EmitDelay") or 0
            local emitCount = any:GetAttribute("EmitCount") or 1
            local emitDuration = any:GetAttribute("EmitDuration") or 0

            local thread = task.spawn(function()
                if emitDelay > 0 and not ignoreDelay then
                    self:wait(emitDelay)
                end

                any.Enabled = value

                if duration then
                    local thread = task.spawn(function()
                        self:wait(duration)
                        any.Enabled = not value
                    end)
                end
            end)
        end
    end

    return part
end

function TimeManager.EmitScaled(self, Part: any, speedScale: number?): any
    local emitList = Part:GetDescendants()
    table.insert(emitList, Part)

    for _, v in emitList do
        if v:IsA("ParticleEmitter") or v:IsA("Beam") then
            local thread = task.spawn(function()
                local emitDelay = tonumber(v:GetAttribute("EmitDelay")) or 0
                local emitCount = math.max(0, math.floor(tonumber(v:GetAttribute("EmitCount")) or 0))
                local emitDuration = tonumber(v:GetAttribute("EmitDuration")) or 0

                local tsStart = tonumber(v:GetAttribute("TimeScale_Start"))
                local tsEnd = tonumber(v:GetAttribute("TimeScale_End"))
                local tsDuration = tonumber(v:GetAttribute("TimeScale_Duration")) or 0

                if v:IsA("ParticleEmitter") then
                    if tsStart then
                        v.TimeScale = tsStart
                    elseif speedScale then
                        v.TimeScale = speedScale
                    end
                end

                if emitDelay > 0 then
                    self:wait(emitDelay)
                end

                if v:IsA("ParticleEmitter") and emitCount > 0 then
                    v:Emit(emitCount)
                end

                if emitDuration > 0 then
                    self:Toggle(v, true, nil, true)

                    if v:IsA("ParticleEmitter") and tsStart and tsEnd and tsDuration > 0 then
                        local elapsed = 0
                        while elapsed < tsDuration and v and v.Parent do
                            local alpha = elapsed / tsDuration
                            v.TimeScale = tsStart + (tsEnd - tsStart) * alpha
                            elapsed += task.wait()
                        end

                        if v and v.Parent then
                            v.TimeScale = tsEnd
                        end
                    end

                    self:wait(emitDuration)
                    if v and v.Parent then
                        self:Toggle(v, false, nil, true)
                    end
                end
            end)
        end
    end

    return Part
end

TimeManager:EmitScaled(game.Workspace.KenpachiVfx)
