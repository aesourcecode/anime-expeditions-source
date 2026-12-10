--[[
    DragModel  -  which drag an item's stored Drag number means, and the rate the motion code
    uses for it.
    The motion code scales a particle's speed by e ^ (-rate * t). Two models give the rate:
      Roblox  (config attribute DragModel = "Roblox")   rate = ln(2) * Drag. The speed halves
              every 1 / Drag seconds, as a native ParticleEmitter's does, so one number means
              one slow-down on both. Every item Transform makes.
      first   (no DragModel attribute)                   rate = Drag. An item made before the
              attribute existed keeps its motion until Fix converts its number and marks it
              (Modules/Migrate/Drag).
    Drag slows the speed of the Speed graph only. Acceleration is not dragged in either model;
    a native emitter drags that too (Part/NativeMotion).
      DragModel.rate(config, key) -> number    key: "Drag", or "ImgDrag" for image particles
      DragModel.isRoblox(config) -> boolean
      DragModel.mark(config)                   puts a config on the Roblox model
      DragModel.toRoblox(drag) -> number       the Roblox Drag that moves as this first-model Drag did
    The rate is proportional to the stored Drag in both models. The Retime tool relies on that:
    it multiplies the stored number by its factor (typeDef.retime multiplyNumbers, Modules/QOL).
    Resize leaves Drag alone: a decay per second does not depend on size.
    No requires. Lightning and Rope keep a Drag of their own kind (damping); it is not read here.
    Consumers: GetData (rate), Transform (mark), Modules/Migrate/Drag (isRoblox, toRoblox, mark).
]]

local DragModel = {}

DragModel.ATTRIBUTE = "DragModel"
DragModel.ROBLOX = "Roblox"

local LN2 = math.log(2)
-- A converted Drag is kept to this many decimals: 1 becomes 1.4427, not
-- 1.4426950408889634.
local CONVERTED_DECIMALS = 4

function DragModel.isRoblox(config)
    return config:GetAttribute(DragModel.ATTRIBUTE) == DragModel.ROBLOX
end

function DragModel.rate(config, key)
    local drag = config:GetAttribute(key)
    if type(drag) ~= "number" then
        return 0
    end
    if DragModel.isRoblox(config) then
        return drag * LN2
    end
    return drag
end

function DragModel.mark(config)
    config:SetAttribute(DragModel.ATTRIBUTE, DragModel.ROBLOX)
end

function DragModel.toRoblox(drag)
    local scale = 10 ^ CONVERTED_DECIMALS
    return math.floor(drag / LN2 * scale + 0.5) / scale
end

return DragModel
