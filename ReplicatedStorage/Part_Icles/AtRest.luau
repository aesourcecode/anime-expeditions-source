--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    AtRest: the native Beams and Lights of a RenderTemplate are off while nothing plays.

    A Beam and a Light ignore the Transparency of the part they sit on, so left on in a hidden
    RenderTemplate they would draw and shine at the source. Transform, and the plugin's Fix for older
    items, turn each off and mark it with ATTRIBUTE; a copy of the RenderTemplate has the marked ones
    on again, and so has the RenderTemplate itself while an Animate play shows it.

      silence(template)   Transform, Fix: the ones that are on and unmarked go off and are marked
      silenceHeld(node)   the same for something about to be put into a RenderTemplate
      needs(template)     true while one is on and unmarked (Migrate/Natives)
      wakeCopy(copy)      one copied instance: on again when marked (Pool.copyBare)
      wake(template)      an Animate play starts on the live RenderTemplate: the marked ones on
      rest(template)      that play is over: the marked ones off

    A marked Beam or Light that is on is left alone by silence and needs (a play or its author turned it
    on). Without a mark a Beam or Light keeps its own Enabled in every copy. A nested transformed item's
    contents are never entered. Only a BasePart's or Attachment's RenderTemplate is silenced; a Model's
    shows its parts at rest, Beams and Lights included.
]]

local EngineAttr = require(script.Parent.EngineAttr)

local AtRest = {}

AtRest.ATTRIBUTE = "_authoredEnabled"

local function isNative(instance)
    return instance:IsA("Beam") or instance:IsA("Light")
end

local function isMarked(instance)
    return instance:GetAttribute(AtRest.ATTRIBUTE) == true
end

-- Turns `node` off and marks it if it is a Beam or Light that is on and unmarked, then
-- the same for what it holds. Returns true when anything changed.
local function silenceTree(node)
    if node:GetAttribute("Transformed") then
        return false
    end
    local changed = false
    if isNative(node) and node.Enabled and not isMarked(node) then
        node:SetAttribute(AtRest.ATTRIBUTE, true)
        node.Enabled = false
        changed = true
    end
    for _, child in ipairs(node:GetChildren()) do
        if silenceTree(child) then
            changed = true
        end
    end
    return changed
end

-- True when a Beam or Light under `node` is on and unmarked.
local function treeNeeds(node)
    if node:GetAttribute("Transformed") then
        return false
    end
    if isNative(node) and node.Enabled and not isMarked(node) then
        return true
    end
    for _, child in ipairs(node:GetChildren()) do
        if treeNeeds(child) then
            return true
        end
    end
    return false
end

-- Sets Enabled on every marked Beam and Light under `node` (writes the user's LIVE
-- instance).
local function setMarked(node, enabled)
    for _, child in ipairs(node:GetChildren()) do
        if not child:GetAttribute("Transformed") then
            if isNative(child) and isMarked(child) and child.Enabled ~= enabled then
                EngineAttr.writeProp(child, "Enabled", enabled)
            end
            setMarked(child, enabled)
        end
    end
end

-- True for a RenderTemplate whose own look is hidden at rest.
function AtRest.applies(template)
    return template ~= nil and (template:IsA("BasePart") or template:IsA("Attachment"))
end

-- Mutates the item's LIVE RenderTemplate (Transform, Fix): every Beam and Light that is
-- on goes off and is marked. Returns true when any did.
function AtRest.silence(template)
    if not AtRest.applies(template) then
        return false
    end
    local changed = false
    for _, child in ipairs(template:GetChildren()) do
        if silenceTree(child) then
            changed = true
        end
    end
    return changed
end

-- The same for `node` and what it holds, before it goes into a hidden RenderTemplate
-- (ForgeConverter/Helpers).
function AtRest.silenceHeld(node)
    return silenceTree(node)
end

function AtRest.needs(template)
    if not AtRest.applies(template) then
        return false
    end
    for _, child in ipairs(template:GetChildren()) do
        if treeNeeds(child) then
            return true
        end
    end
    return false
end

-- `copy` is one instance of a CLONE of a RenderTemplate, attributes copied with it.
function AtRest.wakeCopy(copy)
    if isNative(copy) and isMarked(copy) then
        copy.Enabled = true
    end
end

-- Mutates the LIVE RenderTemplate for an Animate play. Every end of such a play runs rest
-- (Engine's finishAnimate, Lifecycle's cancelAnimation), and each cycle wakes again.
function AtRest.wake(template)
    setMarked(template, true)
end

function AtRest.rest(template)
    setMarked(template, false)
end

return AtRest
