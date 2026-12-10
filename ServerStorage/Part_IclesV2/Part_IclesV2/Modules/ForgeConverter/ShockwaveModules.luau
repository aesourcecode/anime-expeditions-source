--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ShockwaveModules: builds the OnEmit / OnHit ModuleScript sources that converted ring, line and
    debris emitters carry. Each builder takes a `constants` table of values baked from the Forge
    attributes and fills the template's `{{NAME}}` tokens with them as Luau literals.

    API (each returns a source string):
      buildRingOnEmit(c), buildLineOnEmit(c), buildDebrisInheritanceOnEmit(c), buildDebrisImpactOnHit()
]]

local ShockwaveModules = {}

local function _luaBool(v)
    return v and "true" or "false"
end
local function _luaStr(v)
    return string.format("%q", tostring(v or ""))
end
local function _luaVec3(v)
    if typeof(v) ~= "Vector3" then
        v = Vector3.zero
    end
    return string.format("Vector3.new(%g, %g, %g)", v.X, v.Y, v.Z)
end

-- Replaces `{{NAME}}` tokens with vars[NAME], already formatted as Luau.
local function _substitute(template, vars)
    return (
        template:gsub("%{%{([%w_]+)%}%}", function(name)
            local v = vars[name]
            if v == nil then
                return "nil"
            end
            return tostring(v)
        end)
    )
end

-- Ring OnEmit: per-segment raycast down, surface alignment, the hit's colour and
-- material.
local RING_TEMPLATE = [==[
local CollectionService = game:GetService("CollectionService")

local RADIUS = {{RADIUS}}
local SEGMENTS = {{SEGMENTS}}
local RAY_DIR = {{RAY_DIR}}
local RAY_COL_GROUP = {{RAY_COL_GROUP}}
local FILTER_TAG = {{FILTER_TAG}}
local FILTER_TYPE = {{FILTER_TYPE}}
local IGNORE_WATER = {{IGNORE_WATER}}
local IGNORE_CAN_COLLIDE = {{IGNORE_CAN_COLLIDE}}
local MEAN_HEIGHT = {{MEAN_HEIGHT}}
local MEAN_LENGTH = {{MEAN_LENGTH}}
local INWARD_TILT_RAD = -math.atan(MEAN_HEIGHT / math.max(MEAN_LENGTH, 0.001))

return function(payload)
	local slot = (payload.EmitIndex or 1) - 1
	local emitCount = payload.EmitCount or SEGMENTS
	local angle = (slot / emitCount) * math.pi * 2

	local originCF = payload.WorldCFrame
	if not originCF then payload.Kill() return end

	-- Radial ray-origin point in attachment-local XZ plane.
	local radialPos = originCF * CFrame.new(RADIUS * math.cos(angle), 0, RADIUS * math.sin(angle))

	local params = RaycastParams.new()
	params.CollisionGroup = RAY_COL_GROUP
	params.IgnoreWater = IGNORE_WATER
	params.RespectCanCollide = not IGNORE_CAN_COLLIDE
	params.FilterType = Enum.RaycastFilterType[FILTER_TYPE]
	if FILTER_TAG ~= "" then
		params.FilterDescendantsInstances = CollectionService:GetTagged(FILTER_TAG)
	end
	if FILTER_TYPE == "Exclude" then
		params:AddToFilter({ workspace.Terrain, payload.Source })
	end

	local worldRayDir = originCF:VectorToWorldSpace(RAY_DIR)
	local result = workspace:Raycast(radialPos.Position, worldRayDir, params)
	if not result then payload.Kill() return end

	-- Surface basis: right=tangent (perpendicular to radial+normal), up=hit normal.
	local rx = -math.cos(angle)
	local rz = -math.sin(angle)
	local dir = originCF:VectorToWorldSpace(Vector3.new(rx, 0, rz))
	local tangent = dir:Cross(result.Normal)
	if tangent.Magnitude < 0.001 then tangent = originCF.RightVector end
	tangent = tangent.Unit

	local surfaceCF = CFrame.fromMatrix(result.Position, tangent, result.Normal)
		* CFrame.fromOrientation(INWARD_TILT_RAD, 0, 0)
	payload.Teleport(surfaceCF)

	if result.Instance and result.Instance:IsA("BasePart") then
		payload.SetColor(result.Instance.Color)
		payload.Particle.Material = result.Material
		local hitTp = result.Instance.Transparency
		if hitTp ~= 0 then payload.SetTransparency(hitTp) end
	end
end
]==]

function ShockwaveModules.buildRingOnEmit(c)
    return _substitute(RING_TEMPLATE, {
        RADIUS = c.radius,
        SEGMENTS = c.segments,
        RAY_DIR = _luaVec3(c.rayDir),
        RAY_COL_GROUP = _luaStr(c.rayColGroup),
        FILTER_TAG = _luaStr(c.filterTag),
        FILTER_TYPE = _luaStr(c.filterType),
        IGNORE_WATER = _luaBool(c.ignoreWater),
        IGNORE_CAN_COLLIDE = _luaBool(c.ignoreCanCollide),
        MEAN_HEIGHT = c.meanHeight,
        MEAN_LENGTH = c.meanLength
    })
end

-- Line OnEmit: emission clock, per-spawn raycast, per-particle Z rotation.
local LINE_TEMPLATE = [==[
local CollectionService = game:GetService("CollectionService")

local LINE_DIR = {{LINE_DIR}}
local LINE_LENGTH = {{LINE_LENGTH}}
local DURATION = {{DURATION}}
local ROTATION_MIN = {{ROTATION_MIN}}
local ROTATION_MAX = {{ROTATION_MAX}}
local SCALE_START = {{SCALE_START}}
local SCALE_END = {{SCALE_END}}
local SCALE_RAMPS = {{SCALE_RAMPS}}
local RAY_DIR = {{RAY_DIR}}
local RAY_COL_GROUP = {{RAY_COL_GROUP}}
local FILTER_TAG = {{FILTER_TAG}}
local FILTER_TYPE = {{FILTER_TYPE}}
local IGNORE_WATER = {{IGNORE_WATER}}
local IGNORE_CAN_COLLIDE = {{IGNORE_CAN_COLLIDE}}
local MEAN_HEIGHT = {{MEAN_HEIGHT}}
local MEAN_LENGTH = {{MEAN_LENGTH}}
local INWARD_TILT_RAD = -math.atan(MEAN_HEIGHT / math.max(MEAN_LENGTH, 0.001))

local PATH_LOOKUP = {{PATH_LOOKUP}}

local rng = Random.new()

return function(payload)
	local now = os.clock()
	local emissionStart = payload.Source:GetAttribute("_lineEmissionStart")
	if not emissionStart or (now - emissionStart) > (DURATION + 0.5) then
		payload.Source:SetAttribute("_lineEmissionStart", now)
		emissionStart = now
	end

	local elapsed = now - emissionStart
	local rawFrac = math.clamp(elapsed / DURATION, 0, 1)
	-- Path_Curve easing lookup
	local lookupIdx = math.clamp(math.floor(rawFrac * (#PATH_LOOKUP - 1)) + 1, 1, #PATH_LOOKUP)
	local alpha = math.clamp(PATH_LOOKUP[lookupIdx] or rawFrac, 0, 1)

	local originCF = payload.WorldCFrame
	if not originCF then payload.Kill() return end

	local worldLineDir = originCF:VectorToWorldSpace(LINE_DIR)
	local linePos = originCF.Position + worldLineDir * LINE_LENGTH * alpha

	local params = RaycastParams.new()
	params.CollisionGroup = RAY_COL_GROUP
	params.IgnoreWater = IGNORE_WATER
	params.RespectCanCollide = not IGNORE_CAN_COLLIDE
	params.FilterType = Enum.RaycastFilterType[FILTER_TYPE]
	if FILTER_TAG ~= "" then
		params.FilterDescendantsInstances = CollectionService:GetTagged(FILTER_TAG)
	end
	if FILTER_TYPE == "Exclude" then
		params:AddToFilter({ workspace.Terrain, payload.Source })
	end

	local worldRayDir = originCF:VectorToWorldSpace(RAY_DIR)
	local result = workspace:Raycast(linePos, worldRayDir, params)
	if not result then payload.Kill() return end

	local tangent = worldLineDir:Cross(result.Normal)
	if tangent.Magnitude < 0.001 then tangent = originCF.RightVector end
	tangent = tangent.Unit

	local rotZ_rad = math.rad(rng:NextNumber(ROTATION_MIN, ROTATION_MAX))
	local surfaceCF = CFrame.fromMatrix(result.Position, tangent, result.Normal)
		* CFrame.fromOrientation(0, rotZ_rad, 0)
		* CFrame.fromOrientation(INWARD_TILT_RAD, 0, 0)
	payload.Teleport(surfaceCF)

	if result.Instance and result.Instance:IsA("BasePart") then
		payload.SetColor(result.Instance.Color)
		payload.Particle.Material = result.Material
		local hitTp = result.Instance.Transparency
		if hitTp ~= 0 then payload.SetTransparency(hitTp) end
	end

	-- Optional global scale ramp (Scale_Start..Scale_End across Duration).
	-- Disables per-particle size envelope when active (SetSize auto-skips graph).
	if SCALE_RAMPS then
		local currentScale = SCALE_START + (SCALE_END - SCALE_START) * rawFrac
		payload.SetSize(payload.Particle.Size * currentScale)
	end
end
]==]

local function _luaNumberArray(arr)
    if not arr or #arr == 0 then
        return "{0, 1}"
    end
    local parts = table.create(#arr)
    for i, v in ipairs(arr) do
        parts[i] = string.format("%g", v)
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

function ShockwaveModules.buildLineOnEmit(c)
    return _substitute(LINE_TEMPLATE, {
        LINE_DIR = _luaVec3(c.lineDir),
        LINE_LENGTH = c.lineLength,
        DURATION = c.duration,
        ROTATION_MIN = c.rotationMin,
        ROTATION_MAX = c.rotationMax,
        SCALE_START = c.scaleStart,
        SCALE_END = c.scaleEnd,
        SCALE_RAMPS = _luaBool(c.scaleRamps),
        RAY_DIR = _luaVec3(c.rayDir),
        RAY_COL_GROUP = _luaStr(c.rayColGroup),
        FILTER_TAG = _luaStr(c.filterTag),
        FILTER_TYPE = _luaStr(c.filterType),
        IGNORE_WATER = _luaBool(c.ignoreWater),
        IGNORE_CAN_COLLIDE = _luaBool(c.ignoreCanCollide),
        MEAN_HEIGHT = c.meanHeight,
        MEAN_LENGTH = c.meanLength,
        PATH_LOOKUP = _luaNumberArray(c.pathLookup)
    })
end

-- Debris OnEmit: a nearby part's colour and material for each particle
-- (InheritanceEnabled).
local DEBRIS_INHERITANCE_TEMPLATE = [==[
local CollectionService = game:GetService("CollectionService")

local INHERITANCE_RADIUS = {{INHERITANCE_RADIUS}}
local INHERITANCE_MAX_RESULTS = {{INHERITANCE_MAX_RESULTS}}
local RAY_COL_GROUP = {{RAY_COL_GROUP}}
local FILTER_TAG = {{FILTER_TAG}}
local FILTER_TYPE = {{FILTER_TYPE}}
local IGNORE_CAN_COLLIDE = {{IGNORE_CAN_COLLIDE}}

local rng = Random.new()

local function _buildParams()
	local params = OverlapParams.new()
	params.MaxParts = INHERITANCE_MAX_RESULTS
	params.CollisionGroup = RAY_COL_GROUP
	params.RespectCanCollide = not IGNORE_CAN_COLLIDE
	params.FilterType = Enum.RaycastFilterType[FILTER_TYPE]
	if FILTER_TAG ~= "" then
		params.FilterDescendantsInstances = CollectionService:GetTagged(FILTER_TAG)
	end
	if FILTER_TYPE == "Exclude" then
		params:AddToFilter({ workspace.Terrain })
	end
	return params
end

return function(payload)
	-- Reset per-particle impact flag (used by OnHit EmitOnImpact handler).
	payload.Particle:SetAttribute("_impacted", nil)

	local params = _buildParams()
	local parts = workspace:GetPartBoundsInRadius(payload.WorldPosition, INHERITANCE_RADIUS, params)
	local opaque = {}
	for _, p in ipairs(parts) do
		if p.Transparency < 1 then opaque[#opaque + 1] = p end
	end
	if #opaque == 0 then return end

	local iref = opaque[rng:NextInteger(1, #opaque)]
	payload.SetColor(iref.Color)
	payload.Particle.Material = iref.Material
	if iref.Transparency > 0 then
		payload.SetTransparency(iref.Transparency)
	end
end
]==]

function ShockwaveModules.buildDebrisInheritanceOnEmit(c)
    return _substitute(DEBRIS_INHERITANCE_TEMPLATE, {
        INHERITANCE_RADIUS = c.inheritanceRadius,
        INHERITANCE_MAX_RESULTS = c.inheritanceMaxResults,
        RAY_COL_GROUP = _luaStr(c.rayColGroup),
        FILTER_TAG = _luaStr(c.filterTag),
        FILTER_TYPE = _luaStr(c.filterType),
        IGNORE_CAN_COLLIDE = _luaBool(c.ignoreCanCollide)
    })
end

-- Debris OnHit: lets EmitOnImpact fire once per particle.
local DEBRIS_IMPACT_TEMPLATE = [==[
return function(payload)
	-- Single-fire per particle: subsequent bounces don't re-emit.
	if payload.Particle:GetAttribute("_impacted") then return end
	payload.Particle:SetAttribute("_impacted", true)
	-- EmitTarget (sibling EmitOnImpact folder) handles the actual emission
	-- via OnHit.EmitTarget = folder + EmitMode = AtPosition.
	-- This script body is only needed for the single-fire gate.
end
]==]

function ShockwaveModules.buildDebrisImpactOnHit()
    return DEBRIS_IMPACT_TEMPLATE
end

return ShockwaveModules
