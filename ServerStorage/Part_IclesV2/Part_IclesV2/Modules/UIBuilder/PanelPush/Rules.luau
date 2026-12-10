--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelPush/Rules  -  the geometry of one panel giving way to another. Pure: no instances.
    A rect is { Left, Top, Right, Bottom } in screen pixels.
      Rules.overlaps(rect, front) -> boolean
      Rules.giveWay(rect, front, floorWidth, floorHeight, gap)
          Moves one edge of `rect` inward, away from `front`. The edge is the one that clears
          `front` (leaving `gap`) with the least travel while `rect` stays at least floorWidth by
          floorHeight. When no edge can clear it, the edge with the least travel goes as far as
          the floor allows.
]]

-- Rects that share less than this many pixels on an axis do not count as overlapping.
local TOUCH_TOLERANCE = 1

local Rules = {}

function Rules.overlaps(rect, front)
    local sharedWidth = math.min(rect.Right, front.Right) - math.max(rect.Left, front.Left)
    local sharedHeight = math.min(rect.Bottom, front.Bottom) - math.max(rect.Top, front.Top)
    return sharedWidth > TOUCH_TOLERANCE and sharedHeight > TOUCH_TOLERANCE
end

-- Inward travel that clears `front` for each edge, and how far the edge may travel at
-- all.
local function options(rect, front, floorWidth, floorHeight, gap)
    local roomX = math.max(0, rect.Right - rect.Left - floorWidth)
    local roomY = math.max(0, rect.Bottom - rect.Top - floorHeight)
    return {
        { edge = "Left", travel = front.Right + gap - rect.Left, room = roomX },
        { edge = "Right", travel = rect.Right - (front.Left - gap), room = roomX },
        { edge = "Top", travel = front.Bottom + gap - rect.Top, room = roomY },
        { edge = "Bottom", travel = rect.Bottom - (front.Top - gap), room = roomY }
    }
end

function Rules.giveWay(rect, front, floorWidth, floorHeight, gap)
    local clearing = nil
    local nearest = nil
    for _, option in ipairs(options(rect, front, floorWidth, floorHeight, gap)) do
        if nearest == nil or option.travel < nearest.travel then
            nearest = option
        end
        if option.travel <= option.room and (clearing == nil or option.travel < clearing.travel) then
            clearing = option
        end
    end

    local chosen = clearing or nearest
    local travel = math.min(chosen.travel, chosen.room)
    if chosen.edge == "Left" then
        rect.Left += travel
    elseif chosen.edge == "Right" then
        rect.Right -= travel
    elseif chosen.edge == "Top" then
        rect.Top += travel
    else
        rect.Bottom -= travel
    end
end

return Rules
