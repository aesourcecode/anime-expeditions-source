local statPotentialRange = {
    Transform = function(text)
        return tonumber(text)
    end,

    Validate = function(value)
        return value ~= nil and value == math.clamp(value, 0, 1), "Range must be from 0 to 1."
    end,

    Parse = function(value)
        return value
    end
}

return function(registry)
    registry:RegisterType("expeditionAnvilStatRange", statPotentialRange)
end
