--[[

CameraShakePresets

Application-owned camera shakes built with CameraShaker's public instance constructor.
Each preset lookup creates a fresh instance, including rereading the editable TEST values.

--]]

const CameraShaker = require("@packages/CameraShaker")
const CameraShakeInstance = CameraShaker.CameraShakeInstance

const function createShake(magnitude: number, roughness: number, fadeIn: number?, fadeOut: number?)
    assert(type(magnitude) == "number")
    assert(type(roughness) == "number")
    assert(fadeIn == nil or type(fadeIn) == "number")
    assert(fadeOut == nil or type(fadeOut) == "number")

    const shake = CameraShakeInstance.new(magnitude, roughness, fadeIn, fadeOut)
    shake.PositionInfluence = Vector3.new(0.25, 0.25, 0.25)
    shake.RotationInfluence = Vector3.new(1, 1, 1)
    return shake
end

const CameraShakePresets = {
    Evolution = function()
        return createShake(2, 10, 0, 1)
    end,
    Evolution2 = function()
        return createShake(2, 7, 1, 2.5)
    end,
    EvolutionAE = function()
        return createShake(1, 20, 0.2, 1)
    end,
    TEST = function()
        const values = {}
        for value in string.gmatch(script.Test.Value, "[^,]+") do
            values[#values + 1] = tonumber(value)
        end
        return createShake(values[1], values[2], values[3], values[4])
    end
}

return setmetatable({}, {
    __index = function(_, name: string)
        assert(type(name) == "string")
        const create = CameraShakePresets[name]
        if type(create) == "function" then
            return create()
        end
        error(`No preset found with index "{name}"`)
    end
})
