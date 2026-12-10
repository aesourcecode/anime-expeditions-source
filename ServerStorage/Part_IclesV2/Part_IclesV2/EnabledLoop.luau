--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Enabled and CFrame sync connections, and the Insert Script helper.
local TexturePin = require(script.Parent.Modules.Part.TexturePin)

return function(TypeRegistry, Part, ChangeHistoryService, selectionService)
    local M = {}

    -- An emitted clone's nested emitters must not fire again through DescendantAdded.
    local function isInsideEmittedClone(inst)
        local cur = inst
        while cur and cur ~= game do
            if cur:GetAttribute("_PartIcleEmit") then
                return true
            end
            cur = cur.Parent
        end
        return false
    end

    -- Starts and stops an emitter's Enable loop with its config's Enabled. A plain Trail
    -- is not Transformed and stops at the next line.
    function M.connectPartEnabled(v, enabledConns, ptConns)
        if
            not (
                v:IsA("BasePart")
                or v:IsA("Beam")
                or v:IsA("Trail")
                or v:IsA("Light")
                or v:IsA("Sound")
                or v:IsA("Attachment")
                or v:IsA("Model")
                or v:IsA("BlurEffect")
                or v:IsA("BloomEffect")
                or v:IsA("ColorCorrectionEffect")
                or v:IsA("Atmosphere")
                or v:IsA("ImageLabel")
            )
        then
            return
        end
        if not v:GetAttribute("Transformed") or not v:GetAttribute("IsEmitter") then
            return
        end
        if isInsideEmittedClone(v) then
            return
        end
        local config = TypeRegistry.getConfig(v)
        if not config then
            return
        end
        if not enabledConns then
            return
        end
        if enabledConns[v] then
            enabledConns[v]:Disconnect()
            enabledConns[v] = nil
        end
        M.connectPreloadTexture(v, ptConns)
        -- A burst's _PartIclePlaying is cleared by a timer; a place saved during one
        -- keeps the flag and the emitter would never play again. No loop runs at session
        -- start, so it is dropped.
        if v:GetAttribute("_PartIclePlaying") and not Part.ActiveLoops[v] then
            pcall(function()
                v:SetAttribute("_PartIclePlaying", nil)
            end)
        end
        local function handleToggle()
            -- A runtime Part module (an animation event calling AbsoluteEmit) has claimed
            -- this item.
            if v:GetAttribute("_PartIclePlaying") then
                return
            end
            if Part.ActiveLoops[v] then
                task.cancel(Part.ActiveLoops[v])
                Part.ActiveLoops[v] = nil
            end
            if config:GetAttribute("Enabled") == true then
                Part:Enable(v, nil, math.huge)
            end
        end
        if config:GetAttribute("Enabled") == true then
            handleToggle()
        end
        enabledConns[v] = config:GetAttributeChangedSignal("Enabled"):Connect(handleToggle)
    end

    -- Pins the texture while PreloadTexture is on, and follows the toggle.
    function M.connectPreloadTexture(v, ptConns)
        if not ptConns then
            return
        end
        if not (v:IsA("ParticleEmitter") or v:IsA("Trail") or v:GetAttribute("Transformed")) then
            return
        end
        if ptConns[v] then
            ptConns[v]:Disconnect()
            ptConns[v] = nil
        end
        if v:GetAttribute("PreloadTexture") == true then
            TexturePin.pinSubtree(v)
        end
        ptConns[v] = v:GetAttributeChangedSignal("PreloadTexture"):Connect(function()
            if v:GetAttribute("PreloadTexture") == true then
                TexturePin.pinSubtree(v)
            else
                TexturePin.unpinSubtree(v)
            end
        end)
    end

    -- The RenderTemplate follows its source when moved, so the emitter shows in place
    -- before Emit. Emitted clones place themselves; Animate mode writes the
    -- RenderTemplate itself every frame.
    function M.connectRenderTemplateSync(v, rtSyncConns)
        if not v:IsA("BasePart") or v:IsA("Terrain") then
            return
        end
        if not v:GetAttribute("Transformed") then
            return
        end
        if not rtSyncConns then
            return
        end
        if rtSyncConns[v] then
            rtSyncConns[v]:Disconnect()
            rtSyncConns[v] = nil
        end
        local rt = v:FindFirstChild("RenderTemplate")
        if not rt or not rt:IsA("BasePart") then
            return
        end
        if rt.Parent then
            rt.CFrame = v.CFrame
        end
        rtSyncConns[v] = v:GetPropertyChangedSignal("CFrame"):Connect(function()
            if Part.ActiveAnimates[v] then
                return
            end
            if rt and rt.Parent then
                rt.CFrame = v.CFrame
            else
                rt = v:FindFirstChild("RenderTemplate")
                if rt and rt:IsA("BasePart") and rt.Parent then
                    rt.CFrame = v.CFrame
                end
            end
        end)
    end

    function M.insertScript(moduleSource)
        ChangeHistoryService:SetWaypoint("Part-Icles: Before InsertScript")
        -- Taken out, not destroyed: Studio's undo gives back only what was not destroyed.
        local old = workspace:FindFirstChild("Part_Icles")
        if old then
            old.Parent = nil
        end
        local clone = moduleSource:Clone()
        clone.Name = "Part_Icles"
        clone.Parent = workspace
        -- EventsSchema is a child of Part_Icles, so the clone carries its whole require
        -- chain.
        ChangeHistoryService:SetWaypoint("Part-Icles: InsertScript")
        selectionService:Set({ clone })
    end

    return M
end
