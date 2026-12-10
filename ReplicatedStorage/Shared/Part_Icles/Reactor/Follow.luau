--[[
    Follow  -  what Forces do to a play. Part of Reactor/Play, split out for size: Follow.methods
    are mixed into Play, so each takes the play as `self` and reads and writes its own tables.

    A play follows the Forces it was told of for as long as each is alive (play.kicks: record ->
    the pieces that record has kicked). An Impulse kicks each piece once, when its front reaches
    it; a Continuous Force carries what lies in it (Reactor/Driven).

    Following is not waiting. A play's Delay runs from the moment its pieces lie still, and a
    Force that is still alive holds it up (play.held) only while it may yet move a piece here:
    a piece inside its shape that its front has not reached, a Force that is on its way
    somewhere (record.moving, Force/init) and has not kicked every piece, or a flow that still
    covers the place a piece was carried from (Reactor/Driven.capture). An Impulse that stands
    still, and any Force that reaches nothing of the play, holds nothing up.
    Cross-file: Play:step reads play.held, which _followForces works out afresh every step.

    methods: watch(record), strike(record), answer(record, cutsFirst),
    kickAgain(record, kicked, indices), _takeTime(record), _applyImpulse(record, kicked),
    _followForces()
]]

local Fields = require(script.Parent.Parent.Force.Fields)
local Driven = require(script.Parent.Driven)
local Crack = require(script.Parent.Crack)
local Slash = require(script.Parent.Slash)

local RESTING = 0
local GONE = 3

local Follow = {}
local methods = {}
Follow.methods = methods

-- Starts following a Force. False while the play is fading or returning: those finish
-- first.
function methods:watch(record)
    if self.phase ~= "live" then
        return false
    end
    if not self.kicks[record] then
        self.kicks[record] = {}
    end
    return true
end

-- The kick of an Impulse that arrived before this play existed, given NOW: a Reactor
-- whose shards were still being cut (Reactor/init) answers late. An Impulse lasts a frame
-- or two, so one that is merely followed can be over before this play's first step and
-- its kick lost. One still alive is followed as well, and remembers the pieces it has
-- kicked here. Returns true and the list of the pieces it kicked, which a later crack
-- asks for (kickAgain).
function methods:strike(record)
    if self.phase ~= "live" then
        return false
    end
    local kicked = {}
    if not record.ended and self:watch(record) then
        kicked = self.kicks[record]
    end
    self:_applyImpulse(record, kicked)
    self.idleFor = 0
    return true, kicked
end

-- What a play does with a Force that reached its Reactor before the play could answer: an
-- Impulse strikes now, a flow that is still alive is followed. cutsFirst: the Force's
-- blade has a cut of its own to make first (Reactor/Recarve), which holds its kick until
-- then. Returns whether the play answers, and the record's list of the pieces it has
-- kicked.
function methods:answer(record, cutsFirst)
    if record.actsAs == "Impulse" and not cutsFirst then
        return self:strike(record)
    end
    if record.actsAs ~= "Impulse" and record.ended then
        return false, nil
    end
    return self:watch(record), self.kicks[record]
end

-- The kick of an Impulse, given to pieces it has passed by: a later crack (Reactor/Recut)
-- made them or took them over after the Impulse arrived. `kicked` is that Impulse's own
-- list of the pieces it has kicked here, kept by whoever asked for the crack; no other
-- piece is kicked twice.
function methods:kickAgain(record, kicked, indices)
    if self.phase ~= "live" then
        return
    end
    for _, index in ipairs(indices) do
        kicked[index] = nil
    end
    self:_applyImpulse(record, kicked)
    self.idleFor = 0
end

-- A Force that moves a piece of this play lends the play its time. Following one is not
-- enough: a play out of place follows every Force of its Group, however far away.
function methods:_takeTime(record)
    local times = self.times
    local carried = record.time
    if carried and not table.find(times, carried) then
        table.insert(times, carried)
    end
    local own = record.ownTime
    if own and not table.find(times, own) then
        table.insert(times, own)
    end
end

-- One kick for every piece the front of an Impulse has reached since the last frame.
function methods:_applyImpulse(record, kicked)
    local settings = self.settings
    local field = record.field
    local front = record.front
    local strength = record.strength
    local pulls = strength < 0
    local waits = self.recracking[record]
    local moving = record.moving == true
    Slash.kick(self, record, kicked)
    for index, piece in ipairs(self.pieces) do
        local standsBy = waits and (waits == "all" or (piece.strike ~= nil and self.state[index] == RESTING))
        if not kicked[index] and self.state[index] ~= GONE and not piece.fixed and not standsBy then
            local direction, distance, distance01 = Fields.sample(field, self:_position(index), pulls)
            if not direction then
                -- A split is wider than the Linear shape that made it.
                direction, distance, distance01 = Crack.reached(piece, record, pulls)
            end
            if direction and distance <= front then
                kicked[index] = true
                -- Cracked ground that is no wound's: the last Force with an After of its
                -- own has the word.
                if piece.strike and settings.takesAfter and record.after then
                    settings.After = record.after
                    settings.AfterDelay = record.afterDelay or settings.AfterDelay
                end
                local share = Fields.sizeShare(piece.size, record.sizeResponse)
                local spread = 1 + record.variation * (settings.random() * 2 - 1)
                local throw = strength * Fields.kept(record.falloff, distance01) * share * spread
                if math.abs(throw) > self:_holdOf(index) and not Crack.holds(piece) then
                    self:_push(index, direction * Fields.throwSpeed(throw, self:_rolled(index)))
                    self:_takeTime(record)
                elseif piece.strike then
                    Crack.strike(self, index, strength)
                end
            elseif direction or moving then
                -- The front is still on its way to this piece, or the Force itself is.
                self.held = true
            end
        end
    end
end

function methods:_followForces()
    self.held = false
    for record, kicked in pairs(self.kicks) do
        if record.ended then
            self.kicks[record] = nil
        elseif record.actsAs == "Impulse" then
            self:_applyImpulse(record, kicked)
        else
            Driven.capture(self, record)
            -- A flow that is on its way somewhere may yet take up what lies here.
            if record.moving then
                self.held = true
            end
        end
    end
end

return Follow
