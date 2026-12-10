--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    NestedEmit: source-walk dispatcher for nested transformed Part-Icles.

    Walks the SOURCE RenderTemplate (never clones nested-source subtrees). Each transformed leaf fires
    via particle:EnableEmit with link=clonedRoot, which EmitPart's link branch uses for the spawn pose
    and per-frame tracking. parentAlive cancels nested closures when the parent's pData is reclaimed.
]]

local Pool = require(script.Parent.Pool)
local Constants = require(script.Parent.PartConstants)

local NestedEmit = {}

-- Nearest ancestor with a world frame (BasePart / Attachment / Model / Bone), up to the
-- RT root.
local function nearestFrameAncestor(node, sourceRT)
    local cur = node.Parent
    while cur and cur ~= sourceRT do
        if cur:IsA("BasePart") or cur:IsA("Attachment") or cur:IsA("Model") then
            return cur
        end
        cur = cur.Parent
    end
    return sourceRT
end

-- Walks the source RT and fires each Transformed leaf. scaleNode: parent-Model scale
-- chain node each leaf inherits as descCtx.ParentScale. _parentCloneMap: Pool's
-- source-to-clone map, so nested Trail/Beam can rebind Attachment0/1. _linkLocal: the
-- leaf's parent-node offset from the RT root, so a leaf under a Model sub-part spawns and
-- tracks there; nil at the root. _sourceParentCF composes the spawn rotation relative to
-- that parent node instead of doubling its world rotation. decorate(node, descCtx):
-- optional, runs last on each leaf's context (a Container gives each leaf its drive
-- record and keepPlace). _containerDrive and _matte are forwarded to deeper leaves;
-- _rigPlace never is.
function NestedEmit.walk(particle, sourceRT, clonedRoot, parentAlive, emitCtx, scaleNode, decorate)
    if parentAlive and parentAlive[1] == false then
        return
    end
    local parentCloneMap = Pool.cloneMapOf(clonedRoot)
    -- Chains to the grandparent's map so a leaf resolves attachments authored one level
    -- up; pool hits reuse the map, so the chain is refreshed each time.
    local grandMap = emitCtx and emitCtx._parentCloneMap
    if parentCloneMap and grandMap and grandMap ~= parentCloneMap then
        local mt = getmetatable(parentCloneMap)
        if mt then
            mt.__index = grandMap
        else
            setmetatable(parentCloneMap, { __index = grandMap })
        end
    end
    local leaves = {}
    local function visit(node)
        if node:GetAttribute("Transformed") then
            leaves[#leaves + 1] = node
            return
        end
        for _, child in node:GetChildren() do
            visit(child)
        end
    end
    visit(sourceRT)
    if #leaves == 0 then
        return
    end
    local rootCF = Constants.resolveLinkCFrame(sourceRT)
    local function fire(node)
        local descCtx = { ParentScale = scaleNode }
        local parentNode = nearestFrameAncestor(node, sourceRT)
        local parentCF = (parentNode == sourceRT) and rootCF or Constants.resolveLinkCFrame(parentNode)
        descCtx._sourceParentCF = parentCF
        if parentNode ~= sourceRT then
            descCtx._linkLocal = rootCF:ToObjectSpace(parentCF)
        end
        if emitCtx then
            descCtx.ChainCtx = emitCtx.ChainCtx
            descCtx.EmitIndex = emitCtx.EmitIndex
            descCtx.EmitCount = emitCtx.EmitCount
            -- The same play token, so PlayHandle:Disable / SetTimescale / GetParticles
            -- reach nested particles.
            descCtx._playToken = emitCtx._playToken
            descCtx._containerDrive = emitCtx._containerDrive
            descCtx._matte = emitCtx._matte
        end
        descCtx._parentAlive = parentAlive
        descCtx._parentCloneMap = parentCloneMap
        if decorate then
            decorate(node, descCtx)
        end
        particle:EnableEmit(node, clonedRoot, descCtx)
    end
    -- Attachment emitters first: EmitAttachment registers its visual in the map, so
    -- sibling Beams and Trails fired in the same walk bind their ends to it.
    for _, node in ipairs(leaves) do
        if node:IsA("Attachment") then
            fire(node)
        end
    end
    for _, node in ipairs(leaves) do
        if not node:IsA("Attachment") then
            fire(node)
        end
    end
end

-- Gives a leaf its own place under the root: its link offset becomes its own frame in the
-- RenderTemplate instead of its parent node's. A leaf with no frame (a light, a beam)
-- stays on its parent node. _rigPlace is that place for types that read no _linkLocal
-- (Rocks, Lightning, Rope PDataBuilder; CameraShake and Distortion by position). Called
-- from a Container's and a Matte's decorate.
function NestedEmit.keepPlace(node, descCtx, sourceRT)
    if not (node:IsA("BasePart") or node:IsA("Attachment") or node:IsA("Model")) then
        return
    end
    local own = Constants.resolveLinkCFrame(node)
    descCtx._linkLocal = Constants.resolveLinkCFrame(sourceRT):ToObjectSpace(own)
    descCtx._rigPlace = descCtx._linkLocal
    -- LinkCF.spawnFrame adds the leaf's rotation relative to this frame.
    descCtx._sourceParentCF = own
end

-- Clone-side parent for a nested visual: the parent's copyBare clone of the source's
-- nearest BasePart ancestor, else the parent clone root if a BasePart. nil when not
-- nested-driven or nothing suitable was cloned. Consumer: EmitAttachment, which keeps
-- emitted visuals inside the parent clone instead of the source RenderTemplate.
function NestedEmit.resolveCloneParent(sourceNode, link, emitCtx)
    if not emitCtx then
        return nil
    end
    local map = emitCtx._parentCloneMap
    if map then
        local node = sourceNode.Parent
        while node and node ~= workspace do
            local clone = map[node]
            if clone then
                if clone:IsA("BasePart") then
                    return clone
                end
                break
            end
            node = node.Parent
        end
    end
    if emitCtx._parentAlive and link and link:IsA("BasePart") then
        return link
    end
    return nil
end

-- Clone-side holder of a light or sound: the parent copy's copy of the part or attachment
-- the source sits in. nil when not nested-driven or that node was not copied. Consumer:
-- Particle._rideHost (PointLight).
function NestedEmit.cloneOfHolder(sourceNode, emitCtx)
    local map = emitCtx and emitCtx._parentAlive and emitCtx._parentCloneMap
    if not map then
        return nil
    end
    local holder = sourceNode.Parent
    local clone = holder and map[holder]
    if clone and (clone:IsA("BasePart") or clone:IsA("Attachment")) then
        return clone
    end
    return nil
end

-- Emit Into for a leaf its parent emits: a target inside the parent's RenderTemplate, or
-- the parent emitter itself, is the same place in this copy, so each copy holds its own
-- leaf. Read from the parent's own map, not the grandparent's (a leaf would sit in a copy
-- whose end it never hears of). nil for any other target, a top-level play, or a parent
-- with no map (Animate, rigs). Consumer: Particle:GetEmitData (EmitOverrides).
function NestedEmit.copyOf(target, emitCtx)
    local map = emitCtx and emitCtx._parentCloneMap
    if not map or not target then
        return nil
    end
    if not target:GetAttribute("Transformed") then
        return rawget(map, target)
    end
    local template = target:FindFirstChild("RenderTemplate")
    if not template then
        return nil
    end
    return rawget(map, template)
end

-- The parent's alive flag for a light, sound, Container or Matte whose visual sits inside
-- the parent's copy: it ends with that copy, so a pooled copy never carries it into its
-- next play. nil for a top-level play or an Emit Into elsewhere. Engine.step ends the
-- play.
function NestedEmit.parentAliveFor(data, emitCtx)
    if not (emitCtx and emitCtx._parentAlive) then
        return nil
    end
    if data.EmitParent and not data.EmitIntoCopy then
        return nil
    end
    return emitCtx._parentAlive
end

-- The parent's alive flag for any play Emit Into put inside its parent's copy. Resolves
-- the leaf's own Emit Into by copyOf. nil otherwise. Consumers: Particle:_registerEmit;
-- Engine.step.
function NestedEmit.emitIntoAlive(item, emitCtx)
    if not (item and emitCtx and emitCtx._parentAlive and emitCtx._parentCloneMap) then
        return nil
    end
    local emitInto = item:FindFirstChild("EmitParent")
    if not (emitInto and emitInto:IsA("ObjectValue")) then
        return nil
    end
    if not NestedEmit.copyOf(emitInto.Value, emitCtx) then
        return nil
    end
    return emitCtx._parentAlive
end

return NestedEmit
