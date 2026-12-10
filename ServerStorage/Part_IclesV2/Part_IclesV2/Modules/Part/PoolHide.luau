--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    PoolHide: type-dispatched hide/show for pooled visuals.

    hide: Part/Model teleport far away (Trails disabled first to avoid a streak); Beam/PointLight
          Enabled=false; Attachment no-op.
    show: no-op; Trails are restored by PoolHide.restoreTrails after the caller writes the new spawn CFrame.

    The caller's emit setup rewrites Size / CFrame / Color / Transparency on acquire; PoolHide does not
    restore rendering properties.
]]

local FAR_AWAY = Vector3.new(1e9, 1e9, 1e9)
local FAR_CFRAME = CFrame.new(FAR_AWAY)

local PoolHide = {}

-- Snapshots and disables every Trail descendant, BEFORE the teleport. Lifetime is zeroed
-- too: Enabled=false stops only new segments, and old ones would draw a streak across the
-- teleport. Skips the snapshot when one is pending so a same-frame acquire/release cannot
-- overwrite the authored value.
local function disableTrails(root)
    if root:IsA("Trail") then
        pcall(function()
            if root:GetAttribute("_pooledTrailEnabled") == nil then
                root:SetAttribute("_pooledTrailEnabled", root.Enabled)
            end
            if root:GetAttribute("_pooledTrailLifetime") == nil then
                root:SetAttribute("_pooledTrailLifetime", root.Lifetime)
            end
            root.Lifetime = 0
            root.Enabled = false
        end)
        return
    end
    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("Trail") then
            pcall(function()
                if desc:GetAttribute("_pooledTrailEnabled") == nil then
                    desc:SetAttribute("_pooledTrailEnabled", desc.Enabled)
                end
                if desc:GetAttribute("_pooledTrailLifetime") == nil then
                    desc:SetAttribute("_pooledTrailLifetime", desc.Lifetime)
                end
                desc.Lifetime = 0
                desc.Enabled = false
            end)
        end
    end
end

-- Restores each Trail's Lifetime and Enabled from the snapshot and clears the attributes.
local function restoreTrails(root)
    if root:IsA("Trail") then
        pcall(function()
            local priorLife = root:GetAttribute("_pooledTrailLifetime")
            if priorLife ~= nil then
                root.Lifetime = priorLife
            end
            root:SetAttribute("_pooledTrailLifetime", nil)
            local prior = root:GetAttribute("_pooledTrailEnabled")
            if prior ~= nil then
                root.Enabled = prior == true
            end
            root:SetAttribute("_pooledTrailEnabled", nil)
        end)
        return
    end
    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("Trail") then
            pcall(function()
                local priorLife = desc:GetAttribute("_pooledTrailLifetime")
                if priorLife ~= nil then
                    desc.Lifetime = priorLife
                end
                desc:SetAttribute("_pooledTrailLifetime", nil)
                local prior = desc:GetAttribute("_pooledTrailEnabled")
                if prior ~= nil then
                    desc.Enabled = prior == true
                end
                desc:SetAttribute("_pooledTrailEnabled", nil)
            end)
        end
    end
end

-- Bumps cancel + duration gens and disables nested ParticleEmitter / Trail descendants,
-- so pending delayed starts from Particles.EnableEmit cannot land on a reused pooled
-- visual.
local CANCEL_GEN_ATTR = "_PartIcleNativeEmitGen"
local DURATION_GEN_ATTR = "_PartIcleNativeDurationGen"
local function cancelNativeDescendants(root)
    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("ParticleEmitter") or desc:IsA("Trail") then
            pcall(function()
                local cancelCur = desc:GetAttribute(CANCEL_GEN_ATTR) or 0
                desc:SetAttribute(CANCEL_GEN_ATTR, cancelCur + 1)
                local durCur = desc:GetAttribute(DURATION_GEN_ATTR) or 0
                desc:SetAttribute(DURATION_GEN_ATTR, durCur + 1)
                desc.Enabled = false
            end)
        end
    end
end

function PoolHide.hide(instance, kind)
    if not instance or not instance.Parent then
        return
    end

    if kind == "Part" then
        -- disableTrails first, so the snapshot reads the authored Trail.Enabled.
        disableTrails(instance)
        cancelNativeDescendants(instance)
        if instance:IsA("BasePart") then
            pcall(function()
                instance.CFrame = FAR_CFRAME
            end)
        end

    -- Model keeps PivotTo: EmitModel moves clones through the pivot every frame;
    -- Lightning maintains WorldPivot per roll (applyRoll).
    elseif kind == "Model" or kind == "Lightning" then
        disableTrails(instance)
        cancelNativeDescendants(instance)
        pcall(function()
            instance:PivotTo(FAR_CFRAME)
        end)
    elseif kind == "Rocks" or kind == "Rope" then
        -- Rig kinds move parts with BulkMoveTo, which never updates a PrimaryPart-less
        -- Model's STORED pivot, so park every part directly and never trust the pivot.
        disableTrails(instance)
        cancelNativeDescendants(instance)
        for _, chunk in ipairs(instance:GetChildren()) do
            if chunk:IsA("BasePart") then
                pcall(function()
                    chunk.Anchored = true
                    chunk.CanCollide = false
                    chunk.CanTouch = false
                    chunk.CFrame = FAR_CFRAME
                end)
            end
        end
    elseif kind == "Beam" then
        -- Snapshots Color + Transparency so a reacquire with no colorStates graph
        -- restores authored values.
        pcall(function()
            if instance:GetAttribute("_pooledBeamColor") == nil then
                instance:SetAttribute("_pooledBeamColor", instance.Color)
            end
            if instance:GetAttribute("_pooledBeamTransparency") == nil then
                instance:SetAttribute("_pooledBeamTransparency", instance.Transparency)
            end
            instance.Enabled = false
        end)
    elseif kind == "PointLight" then
        pcall(function()
            instance.Enabled = false
        end)
    elseif kind == "Highlight" then
        pcall(function()
            instance.Enabled = false
        end)
    elseif kind == "TrailEmitter" then
        pcall(function()
            instance.Enabled = false
        end)
    elseif kind == "ImageLabel" then
        -- ImageLabel has no .Enabled; Visible=false hides it. Pool.release re-parents to
        -- the pool folder (a GUI under a non-ScreenGui ancestor does not render).
        pcall(function()
            instance.Visible = false
        end)
    elseif kind == "Attachment" then
        -- The Attachment stays at its pose; native PE/Trail descendants are cancelled so
        -- stale delayed starts cannot re-emit. disableTrails first, as in the Part /
        -- Model branches.
        disableTrails(instance)
        cancelNativeDescendants(instance)
        -- Visible is untouched: authored Attachments default to false, and toggling would
        -- show a 3D gizmo.
    end
end

function PoolHide.show(instance, kind)
    if not instance or not instance.Parent then
        return
    end
    -- Symmetric with hide: the Enabled flips stay inside the pool contract.
    if kind == "Beam" then
        -- Restores authored Color + Transparency before re-enable: emit setup writes them
        -- only when a graph is non-empty, so a pooled Beam with no graph would keep the
        -- prior cycle's last frame.
        pcall(function()
            local priorColor = instance:GetAttribute("_pooledBeamColor")
            if priorColor ~= nil then
                instance.Color = priorColor
            end
            instance:SetAttribute("_pooledBeamColor", nil)
            local priorTrans = instance:GetAttribute("_pooledBeamTransparency")
            if priorTrans ~= nil then
                instance.Transparency = priorTrans
            end
            instance:SetAttribute("_pooledBeamTransparency", nil)
            instance.Enabled = true
        end)
    elseif kind == "PointLight" or kind == "Highlight" or kind == "TrailEmitter" then
        pcall(function()
            instance.Enabled = true
        end)
    elseif kind == "ImageLabel" then
        pcall(function()
            instance.Visible = true
        end)
    end
    -- Trails are restored by PoolHide.restoreTrails after the caller sets the new CFrame.
end

-- Call AFTER setting the new spawn CFrame. Restores Trail.Enabled from the snapshot;
-- no-op on fresh clones.
function PoolHide.restoreTrails(instance, kind)
    if not instance or not instance.Parent then
        return
    end
    if
        kind == "Part"
        or kind == "Model"
        or kind == "Attachment"
        or kind == "Lightning"
        or kind == "Rocks"
        or kind == "Rope"
    then
        restoreTrails(instance)
    end
end

return PoolHide
