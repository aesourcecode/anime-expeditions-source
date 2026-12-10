local Range = require(script.Parent.Range)

local Particle = {}

-- Parse EmitDuration attribute (may be string "5,2" range or number)
local function parseDuration(raw)
    if raw == nil then
        return nil
    end
    if typeof(raw) == "number" then
        return raw
    end
    local text = tostring(raw)
    local vals = {}
    for v in text:gmatch("[^,]+") do
        local n = tonumber(v:match("^%s*(.-)%s*$"))
        if n then
            table.insert(vals, n)
        end
    end
    if #vals == 0 then
        return nil
    end
    if #vals == 1 then
        return vals[1]
    end
    local mn, mx = math.min(vals[1], vals[2]), math.max(vals[1], vals[2])
    return Range.RandomValueFromRange(NumberRange.new(mn, mx))
end

local function waitOn(clock, seconds)
    if clock and next(clock) then
        clock:Wait(seconds)
    else
        task.wait(seconds)
    end
end

local function delayOn(clock, seconds, callback)
    if clock and next(clock) then
        clock:Delay(seconds, callback)
    else
        task.delay(seconds, callback)
    end
end

Particle.Emit = function(part: Part, clock)
    for i, v in part:GetDescendants() do
        if v:IsA("ParticleEmitter") then
            delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                v:Emit(v:GetAttribute("EmitCount"))
            end)
        end
    end
end

Particle.EnableEmit = function(part, clock)
    task.spawn(function()
        for i, v in part:GetDescendants() do
            if v:IsA("ParticleEmitter") then
                if v:GetAttribute("EmitCount") then
                    delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                        v:Emit(v:GetAttribute("EmitCount"))
                    end)
                end
                if v:GetAttribute("EmitDuration") then
                    delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                        v.Enabled = true
                        waitOn(clock, v:GetAttribute("EmitDuration"))
                        v.Enabled = false
                    end)
                end
            end
            if v:IsA("Trail") then
                local dur = parseDuration(v:GetAttribute("EmitDuration"))
                if dur and dur > 0 then
                    delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                        v.Enabled = true
                        waitOn(clock, dur)
                        v.Enabled = false
                    end)
                end
            end
        end
    end)
end

Particle.EmitTrail = function(v: Trail, clock)
    local dur = parseDuration(v:GetAttribute("EmitDuration"))
    if dur and dur > 0 then
        delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
            v.Enabled = true
            waitOn(clock, dur)
            v.Enabled = false
        end)
    end
end

Particle.EnableEmitSingle = function(v: Instance, clock)
    task.spawn(function()
        if v:IsA("Trail") then
            local dur = parseDuration(v:GetAttribute("EmitDuration"))
            if dur and dur > 0 then
                delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                    v.Enabled = true
                    waitOn(clock, dur)
                    v.Enabled = false
                end)
            end
        end
        if v:IsA("ParticleEmitter") then
            if v:GetAttribute("EmitCount") then
                delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                    v:Emit(v:GetAttribute("EmitCount"))
                end)
            end
            if v:GetAttribute("EmitDuration") then
                delayOn(clock, v:GetAttribute("EmitDelay") or 0.001, function()
                    v.Enabled = true
                    waitOn(clock, v:GetAttribute("EmitDuration"))
                    v.Enabled = false
                end)
            end
        end
    end)
end

Particle.EnableEmitChildrenAndRepeatForAttachments = function(part, clock)
    task.spawn(function()
        for i, v in part:GetChildren() do
            Particle.EnableEmitSingle(v, clock)
            if v:IsA("Attachment") then
                Particle.EnableEmitChildrenAndRepeatForAttachments(v, clock)
            end
        end
    end)
end

return Particle
