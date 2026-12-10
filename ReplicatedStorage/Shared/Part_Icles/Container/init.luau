--[[
    Container Mixin  -  Emit + Update for Containers: a transformed Part or Attachment that draws
    nothing itself and drives the ParticleEmitters, Beams and Trails it holds.

    Each emit copies the RenderTemplate, fires every emitter the copy holds, at any depth (each
    with its own EmitCount / EmitDelay / EmitDuration) and, for the length of the play, writes their
    Rate, Size, TimeScale, Brightness, SpreadAngle, LightInfluence and LightEmission from the
    Container's graphs, and their Color from its colour by its Color Mode (Container/Drive,
    Container/Colors), at the position its Mode gives each emitter (Container/Clock). Only the COPY is written: the authored emitters in the RenderTemplate keep
    their values through a crash or a save mid-play, and two plays never share a timeline.
    A graph's random envelope is rolled once per play and shared by every emitter.
    An Attachment copy rides a carrier that mirrors the source's part; a Part copy is moved to
    its source every frame. The parts under the copy's root are kept where the RenderTemplate
    has them from its own root (a part's CFrame does not move the parts under it), so an
    emitter on a plain part comes along when the play stands elsewhere or its source moves.
    The copy is destroyed on release (no pool kind).
    Emit only: Lifecycle's Animate dispatch sends a Container here, because Animate plays the
    real RenderTemplate.
    Transformed items inside the RenderTemplate (meshes, attachments, beams, lights ...) are
    carried: fired from the source (NestedEmit) with the copy as their link, each where it stands
    in the RenderTemplate, measured from the RenderTemplate's own frame. Each gets a record
    of what the Container asks of its particles (Drive.collectCarried), handed down as
    emitCtx._containerDrive; a mesh Part reads it for its rate, spread, scale, timescale,
    brightness and colour. The native ParticleEmitters inside a carried mesh's, attachment's or
    model's emitted copy are adopted (Particle:_adoptIntoContainer, called by those emits before
    they fire the copy) and driven like the Container's own, and so are native Beams and Trails
    there. A transformed Beam or Trail the Container carries reads its record in its own update
    (Container/Lines). What a Beam or a Trail does with each graph is in Container/Lines.
    Lights carried by a Container ignore the record.
    Their pending emits stop when the copy is released, so the play is kept at least as long
    as each of them needs. Native Lights in the copy are carried as they are.
]]

local GraphMod = require(script.Parent.Graph)
local RangeMod = require(script.Parent.Range)
local Constants = require(script.Parent.PartConstants)
local Pool = require(script.Parent.Pool)
local NestedEmit = require(script.Parent.NestedEmit)
local ParticlesMod = require(script.Parent.Particles)
local VisualHost = require(script.Parent.VisualHost)
local TypeRegistry = require(script.Parent.TypeRegistry)
local Clock = require(script.Clock)
local Colors = require(script.Colors)
local Drive = require(script.Drive)

-- A play whose clock is held still (timescale 0) is dropped after this long in real time.
local STALLED_PLAY_SECONDS = 180

return function(Particle)
    -- Container discriminator; shared by init.luau Emit dispatch + Lifecycle EmitAnimate
    -- dispatch.
    function Particle._isContainer(item)
        return (item:IsA("BasePart") or item:IsA("Attachment")) and item:GetAttribute("IsContainer") == true
    end

    local function basePartAncestor(instance)
        local parent = instance.Parent
        while parent do
            if parent:IsA("BasePart") then
                return parent
            end
            parent = parent.Parent
        end
        return nil
    end

    -- Parents the copy and returns the carrier it rides, if any. An Attachment copy needs
    -- a part above it: Emit Into, the parent play's copy, a carrier mirroring the
    -- source's part, or the world carrier when the source has none
    -- (VisualHost.worldCarrier).
    local function hostAttachment(particle, item, copy, data, link, emitCtx)
        local worldCFrame = Constants.playOrigin(item.WorldCFrame, emitCtx)
        local parent = data.EmitParent or NestedEmit.resolveCloneParent(item, link, emitCtx)
        local carrier = nil
        if not parent then
            local anchor = basePartAncestor(item)
            if anchor then
                carrier = VisualHost.acquireCarrier(anchor)
                parent = carrier
            else
                parent = VisualHost.worldCarrier()
            end
        end
        local parentCFrame = CFrame.new()
        if parent:IsA("BasePart") then
            parentCFrame = parent.CFrame
        end
        copy.CFrame = parentCFrame:ToObjectSpace(worldCFrame)
        copy.Parent = parent
        return carrier
    end

    -- Parents a Part copy at the play's start frame. Returns true when it must follow its
    -- source.
    local function hostPart(particle, item, copy, data, link, emitCtx)
        local worldCFrame, tiedToSource = Constants.playOrigin(item.CFrame, emitCtx)
        copy.CFrame = worldCFrame
        copy.Parent = data.EmitParent or NestedEmit.resolveCloneParent(item, link, emitCtx) or particle:GetFolder()
        return tiedToSource
    end

    -- The parts under the copy's root, each with its place from that root as the
    -- RenderTemplate holds it. Reads the RenderTemplate; the parts listed are the CLONE's
    -- (Pool's clone map).
    local function layoutOf(copy, template)
        local map = Pool._cloneMaps[copy]
        if not map then
            return nil
        end
        local rootFrame = Constants.resolveLinkCFrame(template)
        local layout = nil
        for source, clone in pairs(map) do
            if clone ~= copy and clone:IsA("BasePart") then
                layout = layout or {}
                table.insert(layout, { part = clone, offset = rootFrame:ToObjectSpace(source.CFrame) })
            end
        end
        return layout
    end

    -- Sets the copy's own parts by where its root stands now. Writes only when the root
    -- has moved.
    local function placeLayout(pData)
        local layout = pData._layout
        if not layout then
            return
        end
        local rootFrame = Constants.resolveLinkCFrame(pData.VisualPart)
        if rootFrame == pData._layoutFrame then
            return
        end
        pData._layoutFrame = rootFrame
        for _, entry in ipairs(layout) do
            entry.part.CFrame = rootFrame * entry.offset
        end
    end

    function Particle:UpdateContainer(pData, dt, currentTime)
        local copy = pData.VisualPart
        if not copy or not copy.Parent then
            return true
        end
        if pData._parentAlive and not pData._parentAlive[1] then
            return true
        end
        if currentTime - pData.StartTime > STALLED_PLAY_SECONDS then
            return true
        end

        local timescale = 1
        if pData._tsOverride ~= nil and currentTime < (pData._tsOverrideUntil or 0) then
            timescale = pData._tsOverride
        end
        timescale = Particle._clockTs(pData, timescale)
        local elapsed = pData._effectiveElapsed
        if not pData._timeFrozen then
            elapsed = math.clamp(elapsed + dt * timescale, 0, pData.LifeTime)
            pData._effectiveElapsed = elapsed
        end

        local followed = pData._followItem
        if followed and followed.Parent then
            copy.CFrame = followed.CFrame
        end
        placeLayout(pData)

        if pData._drives then
            Drive.step(pData, elapsed)
        end
        return elapsed >= pData.LifeTime
    end

    -- Called by EmitPart, EmitAttachment and EmitModel with their new play, before they
    -- fire the native emitters of its copy (a CLONE): carried by a Container, those
    -- emitters are the Container's to drive. Does nothing for a play no Container
    -- carries.
    function Particle:_adoptIntoContainer(pData, emitCtx)
        local record = emitCtx and emitCtx._containerDrive
        if record then
            Drive.adopt(record, pData)
        end
    end

    function Particle:EmitContainer(item, link, emitCtx)
        if not item or not item.Parent then
            return
        end
        local data = self:GetEmitData(item, emitCtx)
        if not data or not data.RenderTemplate then
            return
        end

        local copy = Pool.acquireOrCopyBare(data.RenderTemplate, "Container", false)
        copy.Archivable = false
        -- Silent until fired below: an emitter left Enabled would start on its own once
        -- parented.
        for _, descendant in ipairs(copy:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") then
                descendant.Enabled = false
            end
        end

        local driven = Drive.collect(copy)
        local lines = Drive.collectLines(copy)
        local activeGraphs = Drive.activeGraphs(data.DriveGraphs)
        local colorGraph = Drive.colorGraph(data.DriveColor, data.ColorMode)
        local colorReference = nil
        if colorGraph then
            colorReference = Colors.referenceHue(colorGraph)
        end
        local seeds = {}
        for key, graph in pairs(activeGraphs) do
            seeds[key] = GraphMod.GenerateSeed(graph)
        end
        local timings = {}
        for index, record in ipairs(driven) do
            timings[index] = record.timing
        end
        local containerLife = math.max(RangeMod.RandomValueFromRange(data.Lifetime), 0.001)
        -- A driven TimeScale stretches the native emitters' particles; carried items run
        -- on their own time.
        local carried, carriedByItem = Drive.collectCarried(data.RenderTemplate, function(carriedItem)
            return TypeRegistry.read(carriedItem, "Lifetime")
        end)
        local carriedTimings = {}
        for index, record in ipairs(carried) do
            carriedTimings[index] = record.timing
        end
        -- A slowed Trail keeps its segments longer, as a slowed emitter keeps its
        -- particles.
        local lineTimings = {}
        for index, record in ipairs(lines) do
            lineTimings[index] = record.timing
        end
        local playLength = math.max(
            Clock.playLength(containerLife, timings, Drive.slowestTimescale(driven, activeGraphs)),
            Clock.playLength(containerLife, lineTimings, Drive.lowestTimescale(activeGraphs)),
            Clock.playLength(containerLife, carriedTimings, 1)
        )

        local carrier = nil
        local followItem = nil
        if copy:IsA("Attachment") then
            carrier = hostAttachment(self, item, copy, data, link, emitCtx)
        elseif hostPart(self, item, copy, data, link, emitCtx) then
            followItem = item
        end

        local pData = {
            Type = "Container",
            VisualPart = copy,
            _carrier = carrier,
            Events = data.Events,
            StartTime = os.clock(),
            TotalKeyFrames = 1,
            CurrentStep = -1,
            -- How long the copy is kept: the Container's own length, or longer while an
            -- emitter's or a carried item's last particle can still be in the air.
            LifeTime = playLength,
            PartLife = 0,
            Graphs = {},
            Seeds = seeds,
            _effectiveElapsed = 0,

            -- From here to _sampledPosition: the play as Drive.step reads it.
            Mode = data.Mode,
            ContainerLife = containerLife,
            Driven = driven,
            Lines = lines,
            Carried = carried,
            ActiveGraphs = activeGraphs,
            ColorGraph = colorGraph,
            ColorMode = data.ColorMode,
            ColorReference = colorReference,
            Skips = data.DriveSkips,
            _drives = (next(activeGraphs) ~= nil or colorGraph ~= nil) and (#driven > 0 or #lines > 0 or #carried > 0),
            _values = {},
            _color = nil,
            _sampledPosition = nil,
            _followItem = followItem,
            _layout = layoutOf(copy, data.RenderTemplate),
            _layoutFrame = nil
        }
        pData._sourceItem = item
        -- Before anything fires: an emitter on a plain part emits from where that part
        -- stands.
        placeLayout(pData)
        -- A carried emit that fires after this play is over finds it released and is left
        -- alone.
        for _, record in ipairs(carried) do
            record.play = pData
        end
        pData._onReclaim = function()
            pData._released = true
        end
        -- Riding an emitted parent copy: die with it (see UpdatePointLight).
        if emitCtx and emitCtx._parentAlive and not data.EmitParent then
            pData._parentAlive = emitCtx._parentAlive
        end
        Particle._seedTsOverride(pData, item)

        -- Rate and SpreadAngle only shape particles spawned after they are written, so
        -- the graphs' first values go on before anything fires.
        if pData._drives then
            Drive.step(pData, 0)
        end

        pData._nestedAlive = { true }
        self:_registerEmit(pData, emitCtx)

        -- Everything Drive.collect took is fired: an emitter under a plain part or folder
        -- of the copy is driven like the rest. The copy holds nothing transformed
        -- (Pool.copyBare).
        local alive = self:_makeAliveCheck()
        for _, descendant in ipairs(copy:GetDescendants()) do
            ParticlesMod.EnableEmitSingle(descendant, alive)
        end

        -- Nested Part-Icles: fired from the source RenderTemplate with the copy as their
        -- link, each with its record of what this play asks of it and at its own place in
        -- the RenderTemplate.
        NestedEmit.walk(
            self,
            data.RenderTemplate,
            copy,
            pData._nestedAlive,
            emitCtx,
            nil,
            function(carriedItem, carriedCtx)
                carriedCtx._containerDrive = carriedByItem[carriedItem]
                NestedEmit.keepPlace(carriedItem, carriedCtx, data.RenderTemplate)
            end
        )
    end
end
