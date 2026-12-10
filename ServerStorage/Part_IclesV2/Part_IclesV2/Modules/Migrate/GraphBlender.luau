--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Migrate/GraphBlender  -  a Beam's GraphBlender in its two older shapes.
      hasIssues(gb)  true when the folder holds the TransparencyGraphs / ColorGraphs layout or a
                     state lacks Time, Transparency or Color
      migrate(gb)    rewrites it as one Configuration per state; true when anything changed
    Called by Migrate (getIssues, fix) and handed to Migrate/Convert for Beams. No requires.
]]

local GraphBlender = {}

function GraphBlender.hasIssues(gb)
    if not gb then
        return false
    end
    if gb:FindFirstChild("TransparencyGraphs") or gb:FindFirstChild("ColorGraphs") then
        return true
    end
    for _, child in ipairs(gb:GetChildren()) do
        if child:IsA("Configuration") then
            if
                child:GetAttribute("Time") == nil
                or child:GetAttribute("Transparency") == nil
                or child:GetAttribute("Color") == nil
            then
                return true
            end
        end
    end
    return false
end

function GraphBlender.migrate(gb)
    if not gb then
        return false
    end
    local converted = false
    local tg = gb:FindFirstChild("TransparencyGraphs")
    local cg = gb:FindFirstChild("ColorGraphs")
    -- The folder layout: rebuilt as one Configuration per state.
    if tg or cg then
        local allNames = {}
        -- Folders, or Configurations from a hand edit.
        if tg then
            for _, f in ipairs(tg:GetChildren()) do
                if f:IsA("Folder") or f:IsA("Configuration") then
                    allNames[f.Name] = true
                end
            end
        end
        if cg then
            for _, f in ipairs(cg:GetChildren()) do
                if f:IsA("Folder") or f:IsA("Configuration") then
                    allNames[f.Name] = true
                end
            end
        end
        local sorted = {}
        for name in pairs(allNames) do
            table.insert(sorted, name)
        end
        table.sort(sorted, function(a, b)
            return (tonumber(a) or 0) < (tonumber(b) or 0)
        end)

        -- Each state's Time is the DurationOfBlend before it over the total, across the
        -- sorted states. With no DurationOfBlend anywhere the states are spaced evenly.
        local durations = {}
        local total = 0
        for _, name in ipairs(sorted) do
            local d
            local tf = tg and tg:FindFirstChild(name) or nil
            local cf = cg and cg:FindFirstChild(name) or nil
            local dv = (tf and tf:FindFirstChild("DurationOfBlend")) or (cf and cf:FindFirstChild("DurationOfBlend"))
            if dv and dv:IsA("NumberValue") then
                d = dv.Value
            end
            durations[name] = d or 0
            total = total + (d or 0)
        end

        local cumulative = 0
        for i, name in ipairs(sorted) do
            local trans = NumberSequence.new(0)
            local color = ColorSequence.new(Color3.new(1, 1, 1))
            local time
            if total > 0 then
                time = (i == 1) and 0 or cumulative / total
            else
                time = (#sorted == 1) and 0 or (i - 1) / (#sorted - 1)
            end
            if tg then
                local tf = tg:FindFirstChild(name)
                if tf then
                    if tf:GetAttribute("Time") ~= nil then
                        time = tf:GetAttribute("Time")
                    end
                    local pe = tf:FindFirstChild("Transparency") or tf:FindFirstChildOfClass("ParticleEmitter")
                    if pe then
                        trans = pe.Transparency
                    end
                end
            end
            if cg then
                local cf = cg:FindFirstChild(name)
                if cf then
                    local pe = cf:FindFirstChild("Color") or cf:FindFirstChildOfClass("ParticleEmitter")
                    if pe then
                        color = pe.Color
                    end
                end
            end
            local cfg = Instance.new("Configuration")
            cfg.Name = name
            cfg:SetAttribute("Time", time)
            cfg:SetAttribute("Transparency", trans)
            cfg:SetAttribute("Color", color)
            cfg.Parent = gb
            cumulative = cumulative + durations[name]
        end
        -- Taken out, not destroyed: Studio's undo gives back only what was not destroyed.
        if tg then
            tg.Parent = nil
        end
        if cg then
            cg.Parent = nil
        end
        converted = true
    end
    -- Every state gets the attributes it lacks.
    local configs = {}
    for _, child in ipairs(gb:GetChildren()) do
        if child:IsA("Configuration") then
            table.insert(configs, child)
        end
    end
    table.sort(configs, function(a, b)
        return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
    end)
    for i, cfg in ipairs(configs) do
        if cfg:GetAttribute("Time") == nil then
            cfg:SetAttribute("Time", #configs == 1 and 0 or (i - 1) / (#configs - 1))
            cfg:SetAttribute("_AutoTime", true) -- a default: Add State may respace it
            converted = true
        end
        if cfg:GetAttribute("Transparency") == nil then
            cfg:SetAttribute("Transparency", NumberSequence.new(0))
            converted = true
        end
        if cfg:GetAttribute("Color") == nil then
            cfg:SetAttribute("Color", ColorSequence.new(Color3.new(1, 1, 1)))
            converted = true
        end
    end
    return converted
end

return GraphBlender
