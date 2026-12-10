--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsRocks: wires the Rocks section. (deps) from PropertyInputs/init.

-- Writes to the LIVE RenderTemplate skip TypeRegistry.write, so they bump its _PoolGen
-- here.
local function bumpRTPoolGen(item)
    if not item then
        return
    end
    local rt = item:FindFirstChild("RenderTemplate")
    if not rt then
        return
    end
    local cur = rt:GetAttribute("_PoolGen") or 0
    pcall(function()
        rt:SetAttribute("_PoolGen", cur + 1)
    end)
end

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local parseCSV = deps.parseCSV
    local safeRange = deps.safeRange
    local wireEmissionMode = deps.wireEmissionMode
    local wireItemAttrToggle = deps.wireItemAttrToggle
    local wirePosMode = deps.wirePosMode
    local wireAxisInput = deps.wireAxisInput
    local wireAxisEvenToggles = deps.wireAxisEvenToggles
    local wireConfigButtons = C.wireConfigButtons

    local RK = UI.Rocks
    if not RK then
        return
    end
    local function srk()
        return ctx.selectedRocks
    end

    wireEmissionMode(RK, function()
        return ctx.selectedRocks
    end, "RK")
    wireItemAttrToggle(RK, "PreloadTexture", function()
        return ctx.selectedRocks
    end, "RK")
    C.cInput(RK, "Rate", tonumber, "RK")
    C.cInput(RK, "Keyframes", tonumber, "RK", "TotalKeyFrames")
    C.cInput(RK, "Linger", tonumber, "RK", "PartLife")
    C.cInput(RK, "Lifetime", safeRange, "RK")
    C.cInput(RK, "SpreadAngle", function(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return Vector2.new(v[1], v[2])
    end, "RK")
    for _, k in ipairs({ "ChunkCount", "ChunkScale", "Gravity", "Bounciness", "Friction", "TumbleSpeed" }) do
        C.cInput(RK, k, safeRange, "RK")
    end
    local rangeParser = function(t)
        local v = parseCSV(t, 2)
        if not v then
            return nil
        end
        return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
    end
    wireAxisInput(RK, "Pos", rangeParser, srk, deps.sel.writeForRocks, "AI_RK_POS_")
    wireAxisEvenToggles(RK, "Pos", srk, "RK")
    C.cToggle(RK, "Enabled", "RK")
    C.cToggle(RK, "Pool", "RK")
    C.cToggle(RK, "SinkOut", "RK")
    C.cToggle(RK, "InheritFloor", "RK")
    C.cToggle(RK, "HitPerChunk", "RK")
    C.cDropdown(RK, "Direction", Enum.NormalId, "RK", "EmissionDirection")
    wirePosMode(RK, srk, "RK")

    if RK.BurstMode and RK.BurstMode.setOnChanged then
        RK.BurstMode.setOnChanged(function()
            local items = { table.unpack(ctx.selectedRocks) }
            task.defer(function()
                local text = RK.BurstMode.dropdown.Text
                if text ~= "Directional" and text ~= "Ring" then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set BurstMode")
                for _, item in ipairs(items) do
                    writeProp(item, "BurstMode", text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set BurstMode")
            end)
        end)
    end

    -- On the LIVE RenderTemplate: the chunks copy its material.
    if RK.Material and RK.Material.setOnChanged then
        RK.Material.setOnChanged(function()
            local items = { table.unpack(ctx.selectedRocks) }
            task.defer(function()
                local matName = RK.Material.dropdown.Text
                local ok, mat = pcall(function()
                    return Enum.Material[matName]
                end)
                if ok and mat then
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Material")
                    for _, item in ipairs(items) do
                        local rt = item:FindFirstChild("RenderTemplate")
                        if rt and rt:IsA("BasePart") then
                            rt.Material = mat
                            bumpRTPoolGen(item)
                        end
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set Material")
                end
            end)
        end)
    end

    for _, k in ipairs({ "Speed", "Brightness", "Transparency", "Scale", "Timescale" }) do
        C.cGraphDots(RK, k, srk, readProp, writeProp)
        C.cGraphInline(RK, k, srk, writeProp, "RK_")
    end
    C.cColorDots(RK, "Color", srk, readProp, writeProp)
    C.cColorInline(RK, "Color", srk, writeProp, "RK_")
    C.cColorSwatch(RK, "Color", srk, readProp, writeProp)
    wireConfigButtons(RK, function()
        return ctx.selectedRocks
    end)
end
