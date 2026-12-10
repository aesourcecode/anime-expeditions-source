--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    EmitAt  -  mixin: Particle:EnableEmitAt (one item) and Particle:AbsoluteEmitAt (an item and all
    under it), emits at an origin. Both return a PlayHandle for that call only.
]]

local ParticlesMod = require(script.Parent.Particles)
local PlayHandle = require(script.Parent.PlayHandle)
local EventsSchema = require(script.Parent.EventsSchema)
local Constants = require(script.Parent.PartConstants)
local Log = require(script.Parent.Log)
local _Duration = require(script.Parent.Duration)

-- Warns once per key: a rejected call is an authoring error, not per-frame noise.
local warned = {}
local function warnOnce(key, message)
    if warned[key] then
        return
    end
    warned[key] = true
    Log.warn(message)
end

-- A node that cannot take an origin emits in place (EventsSchema.emitCapabilityReason
-- says why).
local function warnInPlace(node)
    local reason = EventsSchema.emitCapabilityReason(node)
    if not reason then
        return
    end
    warnOnce(
        node.ClassName .. ":" .. tostring(node:GetAttribute("EmissionMode")),
        ("[Part-Icles] EmitAt: %s emits in place: %s"):format(node:GetFullName(), reason)
    )
end

-- origin: a CFrame; a Vector3 (position only); or an instance with a frame, read again at
-- spawn so a delayed emit follows it. Returns cf, resolver, fullPose, or nil and a
-- reason.
local function resolveOrigin(origin, options)
    local kind = typeof(origin)
    local fullPose = options.UseFullOrigin ~= false
    if kind == "CFrame" then
        return origin, options.OriginResolver, fullPose
    end
    if kind == "Vector3" then
        return CFrame.new(origin), options.OriginResolver, false
    end
    if kind == "Instance" and (origin:IsA("PVInstance") or origin:IsA("Attachment") or origin:IsA("Camera")) then
        local resolver = options.OriginResolver
            or function()
                if origin.Parent == nil then
                    return nil
                end
                return Constants.resolveLinkCFrame(origin)
            end
        return Constants.resolveLinkCFrame(origin), resolver, fullPose
    end
    local got = kind == "Instance" and origin.ClassName or kind
    return nil, ("origin must be a CFrame, a Vector3 or an instance with a position (got %s)"):format(got)
end

-- The play's link: "camera" or an instance; nil when none, or when Persist writes it.
local function playLink(options)
    if options.Persist == true then
        return nil
    end
    local link = options.Link
    if link == "camera" then
        return workspace.CurrentCamera
    end
    if typeof(link) == "Instance" then
        return link
    end
    return nil
end

-- Per-play overrides on emitCtx.Overrides (Count, Delay, Duration, LinkMode, EmitParent);
-- the source is not written.
local function buildOverrides(options)
    local overrides = {}
    if options.Persist ~= true then
        if options.LinkMode ~= nil then
            overrides.LinkMode = options.LinkMode
        elseif options.Link ~= nil then
            overrides.LinkMode = "Weld"
        end
        if options.EmitParent ~= nil then
            overrides.EmitParent = options.EmitParent
        end
    end
    if typeof(options.Count) == "number" then
        overrides.Count = options.Count
    end
    if typeof(options.Delay) == "number" then
        overrides.Delay = options.Delay
    end
    if options.Duration ~= nil then
        overrides.Duration = options.Duration
    end
    if next(overrides) == nil then
        return nil
    end
    return overrides
end

-- Persist: Link and EmitParent written onto the source.
local function persistAuthoring(self, node, options)
    if options.Link ~= nil then
        self:SetLink(node, options.Link, options.LinkMode or "Weld")
    end
    if options.EmitParent ~= nil then
        self:SetEmitParent(node, options.EmitParent)
    end
end

return function(Particle)
    -- The call's shared state; nil (after a warning) when the call is rejected.
    local function beginPlay(self, item, origin, options, apiName)
        self:_warnIfNotActivated(apiName)
        options = options or {}
        if not item or not item.Parent then
            warnOnce(
                apiName .. ":item",
                ("[Part-Icles] %s: item is nil or has no parent; nothing emitted."):format(apiName)
            )
            return nil
        end
        local originCF, resolver, fullPose = resolveOrigin(origin, options)
        if not originCF then
            warnOnce(
                apiName .. ":" .. tostring(resolver),
                ("[Part-Icles] %s: %s; nothing emitted."):format(apiName, tostring(resolver))
            )
            return nil
        end
        local overrides = buildOverrides(options)
        local totalDur = _Duration.computeMaxDuration(item, 0, overrides)
        -- Every particle of this call carries the token (via _registerEmit), so the
        -- handle acts on this play only. Loops: its continuous loops; Clones: its raw
        -- copies.
        local token = { Alive = true, Loops = {}, Clones = {}, Duration = totalDur }
        return {
            options = options,
            originCF = originCF,
            resolver = resolver,
            fullPose = fullPose,
            overrides = overrides,
            token = token,
            handle = PlayHandle.new(self, token),
            totalDur = totalDur,
            link = playLink(options),
            -- LinkOverride: spawn at the live link, not the origin, so a delayed emit
            -- follows the link.
            linkWins = options.LinkOverride == true and options.Link ~= nil
        }
    end

    -- emitCtx for one node, with its own origin (offset inside a container).
    local function buildCtx(play, originCF, resolver)
        local options = play.options
        local ctx = {
            ChainCtx = options.ChainCtx,
            UseFullOrigin = play.fullPose,
            -- A play link beats IgnoreLink (Events set IgnoreLink with no link of their
            -- own).
            IgnoreLink = options.IgnoreLink == true and play.link == nil,
            EventDriven = options.EventDriven == true,
            Overrides = play.overrides,
            _playToken = play.token,
            _playLink = play.link
        }
        -- linkWins drops the origin so Emit's link branch spawns at the live link.
        if not play.linkWins then
            ctx.EventOriginCF = originCF
            ctx.EventOriginResolver = resolver
        end
        return ctx
    end

    -- A transformed root: persist when asked, then emit.
    local function emitTransformedRoot(self, item, play)
        warnInPlace(item)
        if play.options.Persist == true then
            persistAuthoring(self, item, play.options)
        end
        self:EnableEmit(item, play.link, buildCtx(play, play.originCF, play.resolver))
        return play.handle, play.totalDur
    end

    -- One transformed item at an origin; options and returns as AbsoluteEmitAt.
    function Particle:EnableEmitAt(item, origin, options)
        local play = beginPlay(self, item, origin, options, "EnableEmitAt")
        if not play then
            return PlayHandle.inert(self), 0
        end
        if not item:GetAttribute("Transformed") then
            warnOnce(
                "EnableEmitAt:" .. item.ClassName,
                ("[Part-Icles] EnableEmitAt: %s is not a Part-Icle; use AbsoluteEmitAt for containers and raw emitters. Nothing emitted."):format(
                    item:GetFullName()
                )
            )
            return PlayHandle.inert(self), 0
        end
        return emitTransformedRoot(self, item, play)
    end

    -- An item and everything under it at an origin. A transformed item emits through the
    -- engine with the origin. A container (BasePart, Model, Attachment): its transformed
    -- descendants emit in place at origin x their offset from its pivot; its raw
    -- ParticleEmitters, Trails and Beams fire on a copy stripped of the transformed ones,
    -- placed at the origin and destroyed after its duration. options: ChainCtx,
    -- OriginResolver (function() -> CFrame, read at spawn) UseFullOrigin the layout and
    -- rotation follow the origin (default); false: position only IgnoreLink ignore the
    -- authored Link; a play Link wins over it Link an instance or "camera", for this play
    -- only LinkMode Follow, Pivot, Weld (the default with a Link), WeldWithoutRotation,
    -- RigidLocal EmitParent where this play's copies go Count, Delay, Duration this
    -- play's EmitCount, EmitDelay, EmitDuration (raw emitters keep theirs) Persist write
    -- Link, LinkMode and EmitParent onto the source instead; ApplyToAll: onto every
    -- transformed descendant too LinkOverride with Link: spawn at the live link, not the
    -- origin EventDriven an Events dispatch: an EmitCount of 0 still fires once Returns
    -- the PlayHandle (inert after a rejected call, never nil) and the duration (nil:
    -- endless).
    function Particle:AbsoluteEmitAt(item, origin, options)
        local play = beginPlay(self, item, origin, options, "AbsoluteEmitAt")
        if not play then
            return PlayHandle.inert(self), 0
        end
        options = play.options
        local originCF = play.originCF
        local fullPose = play.fullPose
        local token = play.token
        local handle = play.handle
        local totalDur = play.totalDur

        if item:GetAttribute("Transformed") then
            return emitTransformedRoot(self, item, play)
        end

        -- Raw Trail / Beam roots have no frame of their own: fire in place.
        if item:IsA("Trail") or item:IsA("Beam") then
            self:_absoluteEmitFire(item, nil, nil)
            return handle, totalDur
        end

        -- A container (or a raw ParticleEmitter).
        if not (item:IsA("BasePart") or item:IsA("Model") or item:IsA("Attachment") or item:IsA("ParticleEmitter")) then
            warnOnce(
                "AbsoluteEmitAt:" .. item.ClassName,
                ("[Part-Icles] AbsoluteEmitAt: %s has no position; pass a Part / Model / Attachment / ParticleEmitter or a transformed item. Nothing emitted."):format(
                    item:GetFullName()
                )
            )
            return PlayHandle.inert(self), 0
        end

        -- One pivot for both the nodes' origins and the copy's place.
        local anchorCF
        if item:IsA("Model") then
            local ok, p = pcall(item.GetPivot, item)
            if ok then
                anchorCF = p
            end
        elseif item:IsA("BasePart") then
            anchorCF = item.CFrame
        elseif item:IsA("Attachment") then
            anchorCF = item.WorldCFrame
        elseif item:IsA("ParticleEmitter") then
            -- A raw emitter borrows its host's frame so the holder inherits the authored
            -- rotation.
            local host = item.Parent
            if host and host:IsA("BasePart") then
                anchorCF = host.CFrame
            elseif host and host:IsA("Attachment") then
                anchorCF = host.WorldCFrame
            end
        end

        local function readWorldCF(it)
            if it:IsA("Model") then
                local ok, cf = pcall(it.GetPivot, it)
                return ok and cf or nil
            end
            if it:IsA("Attachment") then
                return it.WorldCFrame
            end
            if it:IsA("BasePart") then
                return it.CFrame
            end
            -- A light or a sound stands where the part or attachment holding it is.
            if (it:IsA("Light") or it:IsA("Sound")) and it.Parent then
                return readWorldCF(it.Parent)
            end
            return nil
        end

        -- A node's origin inside `base`: the full pose carries the layout, position only
        -- keeps each node's rotation (as Events/EmitTarget.childOrigin; the raw copy is
        -- placed alike).
        local function originFor(base, node)
            if not anchorCF then
                return base
            end
            local nodeCF = readWorldCF(node)
            if not nodeCF then
                return base
            end
            if fullPose then
                return base * anchorCF:ToObjectSpace(nodeCF)
            end
            return nodeCF + (base.Position - anchorCF.Position)
        end

        local function ctxFor(node)
            local resolver = play.resolver
            local nodeResolver
            if resolver then
                -- Per node, or every node would collapse onto the container's origin once
                -- EmitDelay passes.
                nodeResolver = function()
                    local live = resolver()
                    if not live then
                        return nil
                    end
                    return originFor(live, node)
                end
            end
            return buildCtx(play, originFor(originCF, node), nodeResolver)
        end

        -- Persist with ApplyToAll (or LinkOverride): written onto every transformed
        -- descendant first.
        if options.Persist == true and (options.ApplyToAll or play.linkWins) then
            local function applyAuthoring(node)
                if node:GetAttribute("Transformed") then
                    persistAuthoring(self, node, options)
                end
                for _, child in node:GetChildren() do
                    applyAuthoring(child)
                end
            end
            applyAuthoring(item)
        end

        -- Transformed items emit from the original; the walk stops at each one.
        local function walkTransformed(node)
            if node:GetAttribute("Transformed") then
                warnInPlace(node)
                self:EnableEmit(node, play.link, ctxFor(node))
                return
            end
            for _, child in node:GetChildren() do
                walkTransformed(child)
            end
        end
        walkTransformed(item)

        -- SkipClone: the caller placed the copy (Events/EmitTarget's pool); raw emitters
        -- fire on it.
        if options.SkipClone then
            ParticlesMod.EnableEmit(item, self:_makeAliveCheck())
            return handle, totalDur
        end

        -- Raw emitters not under a transformed item; without any, no copy is made.
        local function _underTransformedAncestor(desc)
            local cur = desc.Parent
            while cur and cur ~= item do
                if cur:GetAttribute("Transformed") then
                    return true
                end
                cur = cur.Parent
            end
            return false
        end
        local hasRawEmitter = item:IsA("ParticleEmitter")
        for _, desc in ipairs(item:GetDescendants()) do
            if
                (desc:IsA("ParticleEmitter") or desc:IsA("Trail") or desc:IsA("Beam"))
                and not desc:GetAttribute("Transformed")
                and not _underTransformedAncestor(desc)
            then
                hasRawEmitter = true
                break
            end
        end
        if not hasRawEmitter then
            return handle, totalDur
        end

        local ok, clone = pcall(item.Clone, item)
        if not ok or not clone then
            return handle, totalDur
        end
        pcall(function()
            clone.Archivable = false
        end)

        -- Transformed descendants leave the copy: they fired from the original.
        for _, desc in ipairs(clone:GetDescendants()) do
            if desc:GetAttribute("Transformed") then
                pcall(function()
                    desc:Destroy()
                end)
            end
        end
        -- The copy holds raw emitters only, so its own duration bounds it.
        local cloneDur = _Duration.computeMaxDuration(clone, 0) or 60

        if clone:IsA("BasePart") then
            pcall(function()
                clone.Anchored = true
            end)
        end
        for _, desc in ipairs(clone:GetDescendants()) do
            if desc:IsA("BasePart") then
                pcall(function()
                    desc.Anchored = true
                end)
            end
        end

        -- UseFullOrigin false: the origin's position, the container's rotation.
        local targetCF = originCF
        if not fullPose and anchorCF then
            targetCF = CFrame.new(originCF.Position) * anchorCF.Rotation
        end
        if clone:IsA("Model") then
            pcall(function()
                clone:PivotTo(targetCF)
            end)
        elseif clone:IsA("BasePart") then
            -- With PivotOffset the part's own CFrame lands on targetCF.
            pcall(function()
                clone:PivotTo(targetCF * clone.PivotOffset)
            end)
        else
            -- An Attachment or ParticleEmitter root rides an invisible holder part.
            local holder = Instance.new("Part")
            holder.Name = "_EmitHolder"
            holder.Anchored = true
            holder.CanCollide = false
            holder.CanQuery = false
            holder.CanTouch = false
            holder.Massless = true
            holder.Transparency = 1
            holder.Size = Vector3.new(0.001, 0.001, 0.001)
            holder.Archivable = false
            -- Box-shaped emitters keep their authored emission area.
            if clone:IsA("ParticleEmitter") and item.Parent and item.Parent:IsA("BasePart") then
                holder.Size = item.Parent.Size
            end
            holder.CFrame = targetCF
            if clone:IsA("Attachment") then
                clone.CFrame = CFrame.new()
            end
            clone.Parent = holder
            clone = holder
        end

        clone.Parent = self:GetFolder()
        -- PlayHandle:Disable removes the copy early.
        table.insert(token.Clones, clone)
        -- Only raw emitters remain to fire.
        self:_absoluteEmitFire(clone, nil, nil)

        task.delay(cloneDur, function()
            if clone and clone.Parent then
                pcall(function()
                    clone:Destroy()
                end)
            end
        end)

        return handle, totalDur
    end
end
