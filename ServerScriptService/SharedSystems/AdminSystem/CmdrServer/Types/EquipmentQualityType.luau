local equipmentQualityType = {
    Transform = function(text)
        return tonumber(text)
    end,

    Validate = function(value)
        return value ~= nil and value == math.clamp(value, 0, 1), "Quality must be from 0 to 1."
    end,

    Parse = function(value)
        return value
    end
}

return function(registry)
    registry:RegisterType("equipmentQualityType", equipmentQualityType)
end
