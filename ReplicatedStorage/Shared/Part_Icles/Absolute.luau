--[[
    Absolute Mixin  -  the recursive forms of Emit, Enable, Disable, SetTimescale and ClearTimescale:
    each acts on `item` and on everything below it.
      :AbsoluteEmit(item, _parentFiredPE?, emitCtx?) -> duration: number?
      :AbsoluteEnable(item) / :AbsoluteDisable(item)
      :AbsoluteSetTimescale(item, scale, duration?, permanent?) / :AbsoluteClearTimescale(item)
    One rule for all five: a transformed item is handed to its own method and ends the walk there
    (what is in its RenderTemplate is its own business); anything else is walked through, every
    child at any depth. Emit, Enable and Disable reach the native emitters of a BasePart,
    Attachment or Model in one pass over its descendants and carry a flag down, so that none is
    reached twice.
    Consumers: EmitAt.luau calls :_absoluteEmitFire for raw Trail / Beam roots and its stripped
    clone; the plugin's Emit button and Emit Code tool call :AbsoluteEmit.
    Check: server/emitter-test/run-absolute.sh.
]]

local TypeRegistry = require(script.Parent.TypeRegistry)
local ParticlesMod = require(script.Parent.Particles)
local EngineAttr = require(script.Parent.EngineAttr)
local Duration = require(script.Parent.Duration)
local ClockTime = require(script.Parent.ClockTime)

-- True for a descendant that sits under a transformed item below `root`: that item
-- reaches it.
local function hasTransformedAncestor(descendant, root)
    local parent = descendant.Parent
    while parent and parent ~= root do
        if parent:GetAttribute("Transformed") then
            return true
        end
        parent = parent.Parent
    end
    return false
end

-- True for the holders whose native emitters one pass over their descendants reaches.
local function holdsNatives(item)
    return item:IsA("BasePart") or item:IsA("Attachment") or item:IsA("Model")
end

local function isNative(item)
    return item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam")
end

-- Sets Enabled on every native emitter under `holder` that no transformed item below it
-- owns.
local function setNativesEnabled(holder, enabled)
    for _, descendant in ipairs(holder:GetDescendants()) do
        if
            isNative(descendant)
            and not descendant:GetAttribute("Transformed")
            and not hasTransformedAncestor(descendant, holder)
        then
            if enabled then
                pcall(function()
                    descendant.Enabled = true
                end)
            else
                ParticlesMod.CancelNative(descendant)
            end
        end
    end
end

return function(Particle)
    -- The emit recursion itself. A transformed item runs EnableEmit (its full emit
    -- timing); a raw ParticleEmitter / Trail / Beam is fired by its own attributes;
    -- anything else is walked. `_parentFiredPE` is set once an ancestor's pass has fired
    -- the native emitters below it.
    function Particle:_absoluteEmitFire(item, _parentFiredPE, emitCtx)
        if item:GetAttribute("Transformed") then
            self:EnableEmit(item, nil, emitCtx)
            return
        end

        -- Engine-session predicate threaded into the native helpers so a delayed :Emit /
        -- :Enable does not fire after Particle:Deactivate.
        local alive = self:_makeAliveCheck()

        -- Raw ParticleEmitter: fired by its own attributes, EmitMode included
        -- (Particles.fireEmitter).
        if item:IsA("ParticleEmitter") then
            if _parentFiredPE then
                return
            end
            ParticlesMod.fireEmitter(item, alive)
            return
        end

        -- Raw Trail: enabled for its EmitDuration (a "min,max" range is parsed there).
        if item:IsA("Trail") then
            if _parentFiredPE then
                return
            end
            ParticlesMod.EnableEmitSingle(item, alive)
            return
        end

        -- Raw Beam: enabled for its EmitDuration; without one its Enabled state is left
        -- alone.
        if item:IsA("Beam") then
            if _parentFiredPE then
                return
            end
            local emitDuration = tonumber(item:GetAttribute("EmitDuration")) or 0
            local emitDelay = tonumber(item:GetAttribute("EmitDelay")) or 0
            if emitDuration > 0 then
                local scheduledGen = ParticlesMod.ReadNativeGen(item)
                local function doEmit()
                    if not alive() or not ParticlesMod.IsNativeGenCurrent(item, scheduledGen) then
                        return
                    end
                    ParticlesMod.SetEnabledForDuration(item, emitDuration)
                end
                if emitDelay > 0 then
                    ClockTime.delay(item, emitDelay, doEmit)
                else
                    doEmit()
                end
            end
            return
        end

        local firesNatives = holdsNatives(item) and not _parentFiredPE
        if firesNatives then
            ParticlesMod.EnableEmit(item, alive)
        end

        local covered = firesNatives or _parentFiredPE
        for _, child in item:GetChildren() do
            self:_absoluteEmitFire(child, covered, emitCtx)
        end
    end

    -- Recursive emit. Returns the real time in seconds until the last effect it started
    -- is over (EmitDelay + EmitDuration + Timescale-distorted Lifetime + PartLife, nested
    -- transformed descendants included), or nil when a branch never ends (AnimateLoop
    -- unbounded, Timescale 0). Pair with .await(n) for emit-and-wait. emitCtx threads
    -- through (see init.luau's header).
    function Particle:AbsoluteEmit(item, _parentFiredPE, emitCtx)
        self:_warnIfNotActivated("AbsoluteEmit")
        if not item then
            return 0
        end
        self:_absoluteEmitFire(item, _parentFiredPE, emitCtx)
        return Duration.computeMaxDuration(item, 0)
    end

    -- Recursive enable. A transformed item gets cfg.Enabled = true and
    -- :Enable(math.huge); raw PE / Trail / Beam get Enabled = true.
    function Particle:AbsoluteEnable(item, _parentCovered)
        if not item then
            return
        end
        if item:GetAttribute("Transformed") then
            -- _PartIclePlaying goes on before cfg.Enabled flips: the plugin's EnabledLoop
            -- listener bails on it, so the Enable below is the only loop started.
            EngineAttr.write(item, "_PartIclePlaying", true)
            local config = TypeRegistry.getConfig(item)
            if config then
                EngineAttr.write(config, "Enabled", true)
            end
            self:Enable(item, nil, math.huge)
            return
        end
        if isNative(item) then
            if _parentCovered then
                return
            end
            pcall(function()
                item.Enabled = true
            end)
            return
        end
        local covers = holdsNatives(item) and not _parentCovered
        if covers then
            setNativesEnabled(item, true)
        end
        local covered = covers or _parentCovered
        for _, child in item:GetChildren() do
            self:AbsoluteEnable(child, covered)
        end
    end

    -- Recursive SOFT disable. A transformed item gets :SoftDisable (new emission stops,
    -- live particles finish their Lifetime); raw PE / Trail / Beam get Enabled = false.
    -- For an instant clear that reclaims live clones, call :Disable per item.
    function Particle:AbsoluteDisable(item, _parentCovered)
        if not item then
            return
        end
        if item:GetAttribute("Transformed") then
            self:SoftDisable(item)
            return
        end
        if isNative(item) then
            if _parentCovered then
                return
            end
            ParticlesMod.CancelNative(item)
            return
        end
        local covers = holdsNatives(item) and not _parentCovered
        if covers then
            setNativesEnabled(item, false)
        end
        local covered = covers or _parentCovered
        for _, child in item:GetChildren() do
            self:AbsoluteDisable(child, covered)
        end
    end

    -- Recursive SetTimescale: transformed items and raw ParticleEmitters both end the
    -- walk.
    function Particle:AbsoluteSetTimescale(item, scale, duration, permanent)
        if not item then
            return
        end
        if item:GetAttribute("Transformed") or item:IsA("ParticleEmitter") then
            self:SetTimescale(item, scale, duration, permanent)
            return
        end
        for _, child in item:GetChildren() do
            self:AbsoluteSetTimescale(child, scale, duration, permanent)
        end
    end

    -- Recursive ClearTimescale, the same walk.
    function Particle:AbsoluteClearTimescale(item)
        if not item then
            return
        end
        if item:GetAttribute("Transformed") or item:IsA("ParticleEmitter") then
            self:ClearTimescale(item)
            return
        end
        for _, child in item:GetChildren() do
            self:AbsoluteClearTimescale(child)
        end
    end
end
