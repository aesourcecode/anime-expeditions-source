--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsForce: wires the Force section. (deps) from PropertyInputs/init.

-- TypeDataForce.SHAPES and KINDS, as the two dropdowns list them.
local SHAPES = { Sphere = true, Cone = true, Linear = true, Vortex = true }
local KINDS = { Impulse = true, Continuous = true }
-- What a ground does after this Force's crack: the Reactor's own After, or one of its
-- three.
local AFTERS = { ["Reactor's"] = true, Stay = true, Fade = true, Return = true }
-- TypeDataForce.CUTS: what a Linear Force's blade makes of a part.
local CUTS = { Off = true, Halves = true, Pieces = true, Band = true }
local NUMBER_KEYS = {
    "Rate",
    "Range",
    "Inner",
    "Width",
    "Height",
    "Angle",
    "TravelTime",
    "Lift",
    "Spin",
    "Pull",
    "Variation",
    "Turbulence",
    "SizeResponse",
    "Drag",
    "TurbulenceFrequency",
    "AfterDelay",
    "Pieces",
    "PushAlong",
    "PushApart",
    "CutNoise",
    "CutNoiseScale"
}
local RANGE_KEYS = { "Lifetime", "PositionEvenCycle", "RotationEvenCycle" }
local GRAPH_KEYS = { "Strength", "Timescale", "Speed", "AccelStrength", "MotionTurbulence" }
-- The ObjectValues the Link and Accel toward pickers write. Transform makes them; an
-- older Force gets them at the press.
local PICKED_VALUES = { "Link", "AccelTarget" }

-- Falloff is a share: outside 0 to 1 is stored as the nearest end, so the row shows what
-- the runtime uses.
local function parseShare(text)
    local value = tonumber(text)
    if not value then
        return nil
    end
    return math.clamp(value, 0, 1)
end

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange
    local parseCSV = deps.parseCSV
    local Connections = deps.Connections

    local FC = UI.Force
    if not FC then
        return
    end
    local function selectedForces()
        return ctx.selectedForces
    end

    C.cToggle(FC, "Enabled", "FC")
    for _, key in ipairs(RANGE_KEYS) do
        C.cInput(FC, key, safeRange, "FC")
    end
    for _, key in ipairs(NUMBER_KEYS) do
        C.cInput(FC, key, tonumber, "FC")
    end
    C.cInput(FC, "Falloff", parseShare, "FC")
    -- Group is free text; empty reaches every Reactor.
    C.cInput(FC, "Group", function(text)
        return text
    end, "FC")
    C.cDropdown(FC, "Direction", Enum.NormalId, "FC", "EmissionDirection")

    local function wireStringDropdown(ref, key, allowed)
        if not ref or not ref.setOnChanged then
            return
        end
        ref.setOnChanged(function()
            local items = { table.unpack(ctx.selectedForces) }
            task.defer(function()
                local text = ref.dropdown.Text
                if not allowed[text] then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Force " .. key)
                for _, item in ipairs(items) do
                    writeProp(item, key, text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set Force " .. key)
            end)
        end)
    end
    wireStringDropdown(FC.Shape, "Shape", SHAPES)
    wireStringDropdown(FC.ActsAs, "ActsAs", KINDS)
    wireStringDropdown(FC.After, "After", AFTERS)
    wireStringDropdown(FC.Cut, "Cut", CUTS)

    for _, key in ipairs(GRAPH_KEYS) do
        C.cGraphDots(FC, key, selectedForces, readProp, writeProp)
        C.cGraphInline(FC, key, selectedForces, writeProp, "FC_")
    end

    -- Spawn, Motion and Link: the mesh's rows (BuildPropertiesForce), wired by the Meshes
    -- section's helpers. MoveDirection and MotionTurbulence are the Force's own keys.
    local function parseRange(text)
        local values = parseCSV(text, 2)
        if not values then
            return nil
        end
        return NumberRange.new(math.min(values[1], values[2]), math.max(values[1], values[2]))
    end
    local function parseVector2(text)
        local values = parseCSV(text, 2)
        if not values then
            return nil
        end
        return Vector2.new(values[1], values[2])
    end
    local function parseVector3(text)
        local values = parseCSV(text, 3)
        if not values then
            return nil
        end
        return Vector3.new(values[1], values[2], values[3])
    end

    deps.wireAxisInput(FC, "Pos", parseRange, selectedForces, deps.sel.writeForForces, "AI_FC_POS_")
    deps.wireAxisInput(FC, "Rot", parseRange, selectedForces, deps.sel.writeForForces, "AI_FC_")
    deps.wireAxisEvenToggles(FC, "Pos", selectedForces, "FC")
    deps.wireAxisEvenToggles(FC, "Rot", selectedForces, "FC")
    deps.wirePosMode(FC, selectedForces, "FC")
    deps.wireRotOrder(FC, selectedForces, "FC")

    C.cDropdown(FC, "MoveDirection", Enum.NormalId, "FC")
    C.cInput(FC, "SpreadAngle", parseVector2, "FC")
    C.cInput(FC, "Acceleration", parseVector3, "FC")
    C.cToggle(FC, "InvertMotion", "FC")
    deps.wireDirMode(FC, selectedForces, "FC")
    deps.wireDisplacementMode(FC, selectedForces, "FC")
    deps.wireRotMode(FC, selectedForces, "FC")
    deps.wireAxisGraphSelect(FC, "PosOffset", selectedForces, "FC")
    deps.wireAxisGraphSelect(FC, "RotSpeed", selectedForces, "FC")
    C.cToggleGroup(FC, "AccelerationTowardsInstance", "Force", "Accel toward")

    deps.wireLinkMode(FC, selectedForces)
    deps.wireLinkAxes(FC, selectedForces, "Force_")
    for _, name in ipairs(PICKED_VALUES) do
        local ref = FC[name]
        if ref and ref.configBtn then
            Connections["FC_Ensure_" .. name] = ref.configBtn.Activated:Connect(function()
                for _, item in ipairs(ctx.selectedForces) do
                    if not item:FindFirstChild(name) then
                        local holder = Instance.new("ObjectValue")
                        holder.Name = name
                        holder.Parent = item
                    end
                end
            end)
        end
    end
    C.wireConfigButtons(FC, selectedForces)
end
