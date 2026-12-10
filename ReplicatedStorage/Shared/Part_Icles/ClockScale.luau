--[[
    ClockScale Mixin  -  a speed multiplier an outside clock puts on an item, on top of whatever
    it is authored to do (its Timescale graph, a SetTimescale override, a Container's Timescale).
    Unlike SetTimescale it never replaces the authored timing: 0.5 plays the effect as authored
    at half speed, 0 holds everything where it is until the scale comes back.

    Public API (after :Activate):
      :SetClockScale(item, scale)          one item. 1 or nil clears it. Negative counts as 0.
      :AbsoluteSetClockScale(root, scale)  root and every node below it, nested transformed
                                           items and RenderTemplates included.
    Calling again with a new value moves everything live.

    What follows the scale (ClockTime.luau holds the helpers):
      - particles: every update multiplies its effective timescale by pData._clockScale
        (seeded in RegisterEmit from the source's `_clockScale`, written live here), and the
        engine slides StartTime by it so graphs read in real time keep their shape;
      - emission: the Enable loop's Rate stream and its Duration (Lifecycle);
      - EmitDelay / EmitDuration windows, of items and of native emitters (ClockTime.delay);
      - native ParticleEmitters: TimeScale = (SetTimescale override or authored) x scale,
        clamped to 0..1 (ClockTime.composeNative), in the source, its RenderTemplate and the
        live copies, and in a Container's driven writes (Container/Drive);
      - native Beams: TextureSpeed = its own speed (SetTextureSpeed) x scale, uncapped
        (ClockTime.composeBeam), and in a Container's driven writes (Container/Lines);
      - flipbook and mesh-frame safety caps, Burst-mode trains, PartLife linger.
    A transformed item's own natives are the ones in its subtree that no nested transformed
    item owns. Raw Trails carry the attribute for their delays only, and so do raw Beams beyond
    their TextureSpeed.
]]

local ClockTime = require(script.Parent.ClockTime)
local EngineAttr = require(script.Parent.EngineAttr)
local Pool = require(script.Parent.Pool)

local ATTR = ClockTime.ATTR

-- 1 and anything that is not a number clear the scale.
local function normalize(scale)
    if typeof(scale) ~= "number" or scale ~= scale or scale == 1 then
        return nil
    end
    return math.max(scale, 0)
end

local function isNative(inst)
    return inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
end

local function setNative(native, scale)
    if native:GetAttribute(ATTR) == scale then
        return
    end
    EngineAttr.write(native, ATTR, scale)
    if native:IsA("ParticleEmitter") then
        ClockTime.composeNative(native)
    elseif native:IsA("Beam") then
        ClockTime.composeBeam(native)
    end
    ClockTime.changed(native)
end

-- Natives under `root` that belong to it: nested transformed items and emitted visuals
-- parked under it keep their own.
local function setOwnNatives(root, scale)
    for _, child in ipairs(root:GetChildren()) do
        if not child:GetAttribute("Transformed") and not child:GetAttribute("_PartIcleEmit") then
            if isNative(child) then
                setNative(child, scale)
            end
            setOwnNatives(child, scale)
        end
    end
end

return function(Particle)
    -- Shared update-site helper: the effective ts for a pData (see ClockTime.ts).
    Particle._clockTs = ClockTime.ts

    -- `withNatives` false: the caller's walk reaches the item's natives itself.
    local function setItem(self, item, scale, withNatives)
        if item:GetAttribute(ATTR) == scale then
            return
        end
        EngineAttr.write(item, ATTR, scale)
        ClockTime.changed(item)
        if withNatives then
            setOwnNatives(item, scale)
        end
        -- Pooled copies carry the old TimeScale on their emitters.
        local rt = item:FindFirstChild("RenderTemplate")
        if rt then
            Pool.bumpGen(rt)
        end
        local active = self.ActiveEmits
        for i = 1, #active do
            local pData = active[i]
            if pData and pData._sourceItem == item then
                pData._clockScale = scale
                local visual = pData.VisualPart
                if visual and visual.Parent then
                    setOwnNatives(visual, scale)
                end
            end
        end
        local lingering = self._lingerByItem and self._lingerByItem[item]
        if lingering then
            for _, visual in ipairs(lingering) do
                if visual and visual.Parent then
                    setOwnNatives(visual, scale)
                end
            end
        end
    end

    local function setOne(self, inst, scale, withNatives)
        if inst:GetAttribute("Transformed") then
            setItem(self, inst, scale, withNatives)
        elseif isNative(inst) then
            setNative(inst, scale)
        elseif inst:GetAttribute(ATTR) ~= scale then
            EngineAttr.write(inst, ATTR, scale)
            ClockTime.changed(inst)
        end
    end

    -- Clock scale on one item: a transformed item with its own natives and live
    -- particles, or a raw ParticleEmitter / Trail / Beam. 1 or nil clears it.
    function Particle:SetClockScale(item, scale)
        if not item then
            return
        end
        setOne(self, item, normalize(scale), true)
    end

    -- Clock scale on `root` and everything below it. Unlike AbsoluteSetTimescale the walk
    -- does not stop at a transformed item, so nested emitters and RenderTemplate natives
    -- take it too.
    function Particle:AbsoluteSetClockScale(root, scale)
        if not root then
            return
        end
        scale = normalize(scale)
        setOne(self, root, scale, false)
        for _, descendant in ipairs(root:GetDescendants()) do
            if descendant:GetAttribute("Transformed") or isNative(descendant) then
                setOne(self, descendant, scale, false)
            end
        end
    end
end
