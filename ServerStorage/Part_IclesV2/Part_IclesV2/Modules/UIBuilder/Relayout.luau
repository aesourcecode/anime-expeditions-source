--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Relayout  -  live layout: what a builder takes from Constants.LAYOUT, Constants.MODE.Structure or
    the panel sizes is kept as a slot, a small function run again when the layout changes, so a mode,
    text size, metric or structure switch changes the UI in place instead of rebuilding it.
    UIBuilder:UpdateTheme runs every slot after Constants.refresh, before the colours and Skin.
      Relayout.set(inst, property, compute)   inst[property] = compute(), now and at each run
      Relayout.props(inst, compute)           compute() -> { property = value }: several at once
      Relayout.each(inst, apply)              apply(inst), now and at each run, for what nothing else writes
      Relayout.run()                          every slot again, in the order made
      Relayout.reset()                        a new build starts with none
      Relayout.swap(held) -> was              another build's slots in use (Widgets.buildAside)
      Relayout.hold(inst, property)           the value there now counts as its slots' own, so a
                                              builder's later write (a panel fitted to content) keeps them
      Relayout.value(inst, property)          what inst's newest slot gives now (even one let go): the
                                              default Reset Layout returns to; nil when none lays it
    A property slot gives a new value only while the property still holds the one it last gave: a
    change since (a user resize, a tween) stays. A newer slot on an instance takes the property over
    from older ones. A property Skin holds for a Custom layer (`_skinWas<Property>`, Skin.remember)
    takes the new value there, for Skin to give back when the layer goes. A slot goes once its
    instance is destroyed; a widget parked outside the tree keeps its slots.
]]

local Relayout = {}

local slots = {}
-- Instance -> its slots (strong, swept with `slots`).
local byInstance = {}
-- The slot count at which destroyed instances are next swept.
local sweepAt = 2048
-- True while run() walks the list: a sweep then would move the slots it has yet to reach.
local running = false

-- Destroy locks an instance's Parent at nil; a parked one (Parent set to nil) can still
-- take it.
local function destroyed(inst)
    if inst.Parent ~= nil then
        return false
    end
    return not pcall(function()
        inst.Parent = nil
    end)
end

local function index(slot)
    local list = byInstance[slot.inst]
    if not list then
        list = {}
        byInstance[slot.inst] = list
    end
    table.insert(list, slot)
end

local function sweep()
    local kept = {}
    byInstance = {}
    for _, slot in ipairs(slots) do
        if not destroyed(slot.inst) then
            table.insert(kept, slot)
            index(slot)
        end
    end
    slots = kept
    sweepAt = math.max(2048, #slots * 2)
end

-- Gives a property its new value unless something changed it since the last one given;
-- returns whether it did.
local function give(inst, property, value, hasGiven, given)
    local held = "_skinWas" .. property
    local skinHolds = inst:GetAttribute(held) ~= nil
    local current = if skinHolds then inst:GetAttribute(held) else inst[property]
    if hasGiven and current ~= given then
        return false
    end
    if skinHolds then
        inst:SetAttribute(held, value)
    else
        inst[property] = value
    end
    return true
end

local function apply(slot)
    local inst = slot.inst
    if slot.apply then
        slot.apply(inst)
    elseif slot.property then
        local value = slot.compute()
        if give(inst, slot.property, value, slot.hasGiven, slot.given) then
            slot.hasGiven, slot.given = true, value
        else
            -- Changed by something else: the slot lets go of the property for good.
            slot.released = true
        end
    else
        slot.given = slot.given or {}
        slot.loose = slot.loose or {}
        for property, value in pairs(slot.compute()) do
            if not slot.loose[property] then
                local hasGiven = slot.given[property] ~= nil
                if give(inst, property, value, hasGiven, slot.given[property]) then
                    slot.given[property] = value
                else
                    slot.loose[property] = true
                end
            end
        end
    end
end

local function propertiesOf(slot)
    if slot.property then
        return { [slot.property] = true }
    end
    local given = {}
    for property in pairs(slot.given or {}) do
        given[property] = true
    end
    return given
end

-- The older slots on the new slot's instance let go of the properties it gives.
local function supersede(slot)
    local older = byInstance[slot.inst]
    if not older or slot.apply then
        return
    end
    local taken = propertiesOf(slot)
    for _, other in ipairs(older) do
        if other == slot then
            continue
        elseif other.property and taken[other.property] then
            other.released = true
        elseif other.property == nil and other.apply == nil then
            other.loose = other.loose or {}
            for property in pairs(taken) do
                other.loose[property] = true
            end
        end
    end
end

-- In the list before its first apply: slots an each slot makes as it runs come after it.
local function add(slot)
    table.insert(slots, slot)
    index(slot)
    apply(slot)
    supersede(slot)
    if not running and #slots >= sweepAt then
        sweep()
    end
end

function Relayout.set(inst, property, compute)
    add({ inst = inst, property = property, compute = compute })
    return inst
end

function Relayout.props(inst, compute)
    add({ inst = inst, compute = compute })
    return inst
end

function Relayout.each(inst, applyTo)
    add({ inst = inst, apply = applyTo })
    return inst
end

function Relayout.run()
    sweep()
    -- A slot that remakes its widget may make slots of its own: those ran as they were
    -- made.
    local count = #slots
    running = true
    for position = 1, count do
        local slot = slots[position]
        if not slot.released and not destroyed(slot.inst) then
            apply(slot)
        end
    end
    running = false
end

function Relayout.reset()
    slots = {}
    byInstance = {}
    sweepAt = 2048
end

-- Puts `held` (another build's slots, or nil) in use and returns the ones that were, so a
-- build kept apart (Widgets.buildAside) never gets the UI's relayouts.
function Relayout.swap(held)
    local was = { slots = slots, byInstance = byInstance, sweepAt = sweepAt }
    held = held or { slots = {}, byInstance = {}, sweepAt = 2048 }
    slots, byInstance, sweepAt = held.slots, held.byInstance, held.sweepAt
    return was
end

function Relayout.hold(inst, property)
    for _, slot in ipairs(byInstance[inst] or {}) do
        if slot.property == property and not slot.released then
            slot.hasGiven, slot.given = true, inst[property]
        elseif
            slot.property == nil
            and slot.apply == nil
            and slot.given
            and slot.given[property] ~= nil
            and not slot.loose[property]
        then
            slot.given[property] = inst[property]
        end
    end
end

function Relayout.value(inst, property)
    local list = byInstance[inst] or {}
    for position = #list, 1, -1 do
        local slot = list[position]
        if slot.property == property then
            return slot.compute()
        elseif slot.property == nil and slot.apply == nil then
            local value = slot.compute()[property]
            if value ~= nil then
                return value
            end
        end
    end
    return nil
end

-- How many slots there are, for the checks.
function Relayout.count()
    return #slots
end

return Relayout
