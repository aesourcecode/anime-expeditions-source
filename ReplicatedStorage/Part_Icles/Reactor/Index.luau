--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Index  -  which Reactors a Force could reach. A Reactor is found by its tag (set by
    TransformReactor), so nothing is scanned: a place with no Reactors costs one empty list.
    Index.reaches is a first, generous test (a ball around the Reactor against a ball around
    the Force's shape); Reactor/Play decides piece by piece.
    Index.unmark makes a copy of a Reactor an ordinary instance again (Reactor/Display's
    stand-ins, the plugin's Modules/Scatter).
]]

local CollectionService = game:GetService("CollectionService")

local Index = {}

Index.TAG = "PartIcleReactor"
-- The item attributes TransformReactor (Reactor/init.luau) stamps; one added there is
-- added here.
Index.MARKS = {
    "Transformed",
    "Qwinkle",
    "IsReactor",
    "IsEmitter",
    "EmitCount",
    "EmitDuration",
    "EmitDelay",
    "EmissionMode",
    "AnimateLoop"
}

-- Every tagged Reactor that is in the world right now.
function Index.reactors()
    local found = {}
    for _, reactor in ipairs(CollectionService:GetTagged(Index.TAG)) do
        if reactor:IsDescendantOf(workspace) and not reactor:GetAttribute("_PartIcleEmit") then
            table.insert(found, reactor)
        end
    end
    return found
end

-- The farthest any point of a field's shape is from its origin.
function Index.reachOf(field)
    if field.shape == "Linear" then
        return math.sqrt(
            field.range * field.range + field.halfWidth * field.halfWidth + field.halfHeight * field.halfHeight
        )
    elseif field.shape == "Vortex" then
        return math.sqrt(field.range * field.range + field.height * field.height)
    end
    return field.range
end

function Index.reaches(field, centre, radius)
    return (centre - field.origin.Position).Magnitude <= radius + Index.reachOf(field)
end

-- Takes a Reactor's attributes and tag off a COPY of one. Never called on the Reactor
-- itself.
function Index.unmark(copy)
    for _, mark in ipairs(Index.MARKS) do
        copy:SetAttribute(mark, nil)
    end
    copy:RemoveTag(Index.TAG)
end

-- A Force's Group reaches a Reactor when it is empty or the same.
function Index.groupMatches(forceGroup, reactorGroup)
    return forceGroup == "" or forceGroup == reactorGroup
end

return Index
