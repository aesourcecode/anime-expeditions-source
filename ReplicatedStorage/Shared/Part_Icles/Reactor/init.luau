--[[
    Reactor Mixin  -  a transformed Model or Part whose parts are pieces that Forces push.

    A Reactor at rest is nothing to the runtime: no play, no update. When a Force is emitted,
    every Reactor it could reach (Reactor/Index) gets a play (Reactor/Play) that follows the
    Force's record, and a pData so the engine steps it. The play moves stand-ins and hides the
    originals (Reactor/Display); the originals themselves are never moved.
    A play whose pieces lie where they fell goes dormant: its pData leaves ActiveEmits and it
    costs nothing until another Force reaches it or it is restored.

    Emit(reactor) never lets a piece go: a Reactor stands as built until a Force reaches it.
    Emit puts it back (the stand-ins of a play in progress are removed) and, emitted at an origin
    (EmitAt, an event), stands it up at that place as stand-ins (Play:place), where Forces find
    it. Emitting it again moves it there. Forces are another matter: a Force emitted again
    pushes the pieces from where they lie.
    Disable(reactor), the engine's shut-down and a Reactor that leaves the world all restore:
    stand-ins removed, originals shown.

    With Break = "Shards" a part's pieces are real fragments the engine cuts (Reactor/Shards),
    and that cut yields. A Reactor whose shards are kept answers a Force at once, as any other.
    One whose shards are not there yet is cut first (Particle._reactorCutting holds it and the
    Forces that arrived meanwhile) and answers a few frames late: a Force still alive is
    followed, an Impulse already over strikes once (Play:strike). PrepareReactor cuts ahead, so
    the first Force finds the shards ready; the engine does it for every Reactor when a game
    starts (PrepareReactors, from Engine's Activate), and the plugin when one is selected.
    With Shard Pattern "Around hit" the points gather where the first Force is, so the cut can
    only be made when that Force arrives: such a Reactor always answers its first Force late.
    "Cracks" is cut around the first Force as well, as cracked ground (Reactor/Sites.cracks,
    Reactor/Crack): its rings go as far as that Force's Range, and only the parts they reach are
    cut. The cut stands until the Reactor is put back, and a later Impulse elsewhere on the same
    ground cracks it again there: the pieces still standing within its rings are cut around its
    own hit (Reactor/Recrack, a few frames late as a first cut is). A part cut this way stays
    solid to its own pieces in the air, so what is thrown out of the crater lands on the ground
    around it.
    Break = "Blocks" takes the same road for every part that is not a plain box: the engine cuts
    it around an even grid of points, ahead of time as Even shards are. A plain box is cut by
    arithmetic when the play is made (Reactor/Pieces, Reactor/Dice) and waits for nothing.
    Cross-file: Lifecycle.Disable calls RestoreReactor and Engine's Deactivate calls
    RestoreAllReactors; without them a hidden original stays hidden for the session.
    Reactor/Entries makes and discards the entries, and reads and writes the two tables kept
    here on Particle (_reactorPlays, _reactorCutting).
    Engine's Activate calls ShowStrandedReactors: a part left hidden by a session that never
    put it back is shown when the next one starts.
    What one Force sets off breaks in one frame (Reactor/Batch): telling a Force to the
    Reactors is a pass, the Reactors it finds at rest answer together when the pass's last cut
    is in (_tellEntry), and one that needs no cut waits for those that do. A Reactor already
    out of place follows at once: nothing of it waits to break.
    A mesh part-icle whose config says Reacts becomes a Reactor of its own when a Force reaches
    its emitted copy (Reactor/HandOver, applied below): its entry has an owner (Reactor/Owned),
    carries no tag, and is ended, copy and all, where a Reactor would be put back.
]]

local CollectionService = game:GetService("CollectionService")

local TypeRegistry = require(script.Parent.TypeRegistry)
local ForceRegistry = require(script.Parent.Force.Registry)
local Index = require(script.Index)
local Entries = require(script.Entries)
local Pieces = require(script.Pieces)
local Display = require(script.Display)
local Owned = require(script.Owned)
local HandOver = require(script.HandOver)
local Batch = require(script.Batch)

return function(Particle)
    -- reactor -> its entry (Reactor/Entries): every Reactor that is not at rest.
    Particle._reactorPlays = {}
    -- reactor -> { records, place, emitCtx }: every Reactor whose shards are being cut
    -- right now.
    Particle._reactorCutting = {}

    -- Reactor discriminator; shared by init.luau Emit dispatch + Lifecycle EmitAnimate
    -- dispatch.
    function Particle._isReactor(item)
        return (item:IsA("Model") or item:IsA("BasePart")) and item:GetAttribute("IsReactor") == true
    end

    -- Marks a Model or Part as a Reactor: the config, the item attributes every
    -- transformed item carries (listed again as Reactor/Index.MARKS, which a copy is
    -- cleared of), and the tag Reactor/Index finds it by. Nothing under it is changed.
    function Particle:TransformReactor(item, typeDef)
        if item:GetAttribute("Transformed") then
            return
        end
        TypeRegistry.createConfig(item, typeDef)
        item:SetAttribute("Transformed", true)
        item:SetAttribute("Qwinkle", true)
        item:SetAttribute("EmitCount", 1)
        item:SetAttribute("EmitDuration", 0)
        item:SetAttribute("EmitDelay", 0)
        item:SetAttribute("IsEmitter", true)
        item:SetAttribute("EmissionMode", "Emit")
        item:SetAttribute("AnimateLoop", false)
        CollectionService:AddTag(item, Index.TAG)
        pcall(function()
            Particle.TransformCompleted:Fire(item)
        end)
    end

    -- A ball around a Reactor at rest, without reading its pieces. A Reactor that is one
    -- part may hold more parts (Modules/Scatter places its copies under it): the ball
    -- takes them in.
    local function roughBounds(reactor)
        if reactor:IsA("Model") then
            local frame, size = reactor:GetBoundingBox()
            return frame.Position, size.Magnitude / 2
        end
        local centre = reactor.ExtentsCFrame.Position
        local radius = reactor.ExtentsSize.Magnitude / 2
        for _, descendant in ipairs(reactor:GetDescendants()) do
            if descendant:IsA("BasePart") then
                radius = math.max(
                    radius,
                    (descendant.ExtentsCFrame.Position - centre).Magnitude + descendant.ExtentsSize.Magnitude / 2
                )
            end
        end
        return centre, radius
    end

    -- Whether a Force just emitted could reach a Reactor at rest.
    local function couldReach(record, reactor)
        local config = TypeRegistry.getConfig(reactor)
        if not config or not Index.groupMatches(record.group, config:GetAttribute("Group") or "") then
            return false
        end
        local centre, radius = roughBounds(reactor)
        return Index.reaches(record.field, centre, radius)
    end

    -- Tells an entry of a Force. One that nothing has moved yet (fresh: made for this
    -- Force, or still waiting since an earlier telling) answers with the rest of the
    -- Force's pass (Reactor/Batch); its grounds are struck now, which makes their cuts
    -- the pass's own. Any other entry follows at once. Reactor/HandOver tells the entries
    -- of copies through it too.
    function Particle:_tellEntry(entry, record, fresh)
        local waiting = entry.waiting
        if not fresh and not waiting then
            Entries.follow(self, entry, record)
            return
        end
        if entry.wounds then
            entry.wounds:strike(record)
        end
        if waiting then
            if not table.find(waiting, record) then
                table.insert(waiting, record)
            end
            return
        end
        waiting = { record }
        entry.waiting = waiting
        Batch.hold(function(late)
            entry.waiting = nil
            local reactor = entry.reactor
            local owner = entry.owner
            if self._reactorPlays[reactor] ~= entry or (owner and owner.leaving) then
                return
            end
            -- A copy's Impulse strikes whenever it is answered: it may be over before the
            -- play's first step.
            late = late or owner ~= nil
            for _, told in ipairs(waiting) do
                if self._reactorPlays[reactor] == entry then
                    Entries.follow(self, entry, told, late)
                end
            end
            -- Nothing of it moved and no Force is left to move it: it is at rest again.
            if self._reactorPlays[reactor] == entry and not entry.pData then
                Entries.discard(self, entry)
            end
        end)
    end

    -- One pass over the Reactors for one Force (Reactor/Batch.pass runs it).
    local function tellReactors(self, record)
        for _, reactor in ipairs(Index.reactors()) do
            local entry = self._reactorPlays[reactor]
            local fresh = false
            if entry then
                if not Index.groupMatches(record.group, entry.group) then
                    entry = nil
                end
            elseif couldReach(record, reactor) then
                local cutting
                entry, cutting = Entries.entryFor(self, reactor, nil, record)
                fresh = entry ~= nil
                if cutting then
                    Entries.owe(cutting, record)
                end
            end
            if entry then
                self:_tellEntry(entry, record, fresh)
            end
        end
        self:_followReacted(record)
    end

    -- A Force was emitted, or has moved since Reactors were last told (Force/Registry
    -- announces it again): every Reactor it could reach starts following it. A Reactor
    -- already out of place follows any Force of its Group: its pieces may lie far from
    -- where it stood. Safe to call again for a record a Reactor already follows.
    function Particle:_reactToForce(record)
        if not self.Connection then
            return
        end
        Batch.pass(tellReactors, self, record)
    end

    function Particle:UpdateReactor(pData, dt, currentTime)
        local entry = pData._entry
        local reactor = entry.reactor
        if not reactor.Parent or self._reactorPlays[reactor] ~= entry then
            Entries.putBack(entry)
            if self._reactorPlays[reactor] == entry then
                self._reactorPlays[reactor] = nil
                Owned.gone(self, entry.owner, false)
            end
            return true
        end

        -- The slowest Container among those whose Forces reached this play; SetTimescale
        -- wins.
        local timescale = ForceRegistry.slowest(entry.play.times)
        local override = nil
        if pData._tsOverride ~= nil and currentTime < (pData._tsOverrideUntil or 0) then
            override = pData._tsOverride
            timescale = override
        end
        -- Clock scale: on the time this play and its wounds are stepped by.
        dt = Particle._clockTs(pData, dt)
        local frozen = pData._timeFrozen == true
        local step = 0
        if not frozen then
            step = dt * math.max(timescale, 0)
        end

        local status = Entries.step(entry, step, dt, override, frozen)
        if status == "active" then
            return false
        end
        if status == "done" then
            self._reactorPlays[reactor] = nil
            Owned.gone(self, entry.owner, true)
        elseif Owned.spent(entry) then
            -- A copy that has reacted and has nothing left to show: sunk away, or lost in
            -- the air.
            Entries.discard(self, entry, true)
        end
        return true
    end

    -- Emit on a Reactor: it is put back as built, which removes the stand-ins of a play
    -- in progress, and nothing is let go. Where its parts stand that is all: they wait
    -- for a Force. Emitted at an origin, it is stood up there as stand-ins, the parts
    -- hidden where they are.
    function Particle:EmitReactor(item, link, emitCtx)
        if not item or not item.Parent then
            return
        end
        local standing = self._reactorPlays[item]
        if standing then
            Entries.discard(self, standing)
        end
        Entries.forget(self._reactorCutting[item])
        if not Entries.emitOrigin(emitCtx) then
            return
        end
        local entry, cutting = Entries.entryFor(self, item, emitCtx)
        if cutting then
            cutting.place = true
            cutting.emitCtx = emitCtx
        end
        if not entry then
            return
        end
        entry.play:place()
        if not Entries.resume(self, entry) then
            Entries.discard(self, entry)
        end
    end

    -- Puts one Reactor back as it was built. One whose shards are being cut gets no play.
    function Particle:RestoreReactor(item)
        Entries.forget(self._reactorCutting[item])
        local entry = self._reactorPlays[item]
        if entry then
            Entries.discard(self, entry)
        end
    end

    function Particle:RestoreAllReactors()
        for _, cutting in pairs(self._reactorCutting) do
            Entries.forget(cutting)
        end
        for _, entry in pairs(table.clone(self._reactorPlays)) do
            Entries.discard(self, entry)
        end
        -- A copy whose cut was still being made has no entry to discard.
        for _, owner in ipairs(table.clone(self._reacted)) do
            Owned.gone(self, owner, false)
        end
    end

    -- Shows every Reactor part that is hidden with no play to answer for it. A session
    -- that ended without putting its Reactors back (a crash, a plugin reloaded while
    -- ground was cracked) leaves them hidden, and the next session sweeps away the
    -- stand-ins that stood for them. Engine's Activate calls it: a runtime that starts
    -- has no play yet.
    function Particle:ShowStrandedReactors()
        for _, reactor in ipairs(Index.reactors()) do
            if not self._reactorPlays[reactor] then
                for _, part in ipairs(Pieces.parts(reactor)) do
                    if part.LocalTransparencyModifier ~= 0 then
                        Display.unhide(part)
                    end
                end
            end
        end
    end

    -- Cuts a Reactor's shards now, so that its first Force finds them kept. Returns at
    -- once; the cut takes a few frames. Nothing to do for a Reactor that is out of place,
    -- that the engine does not cut, or whose points gather around a hit that has not come
    -- yet.
    function Particle:PrepareReactor(item)
        Entries.prepare(self, item)
    end

    -- Every Reactor in the world. Engine's Activate calls it when a game starts.
    function Particle:PrepareReactors()
        for _, reactor in ipairs(Index.reactors()) do
            self:PrepareReactor(reactor)
        end
    end

    HandOver(Particle)

    ForceRegistry.onAdded(function(record)
        Particle:_reactToForce(record)
    end)
end
