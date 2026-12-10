local Info = require(script.Parent.Info)

local function verifyVolume(newValue: unknown): boolean?
    if typeof(newValue) ~= "number" then
        return
    end
    if newValue ~= newValue then
        return
    end
    if newValue < Info.MusicVolume.Min or newValue > Info.MusicVolume.Max then
        return
    end
    return true
end

local function verifyUIScale(newValue: unknown): boolean?
    if typeof(newValue) ~= "number" then
        return
    end
    if newValue ~= newValue then
        return
    end
    if newValue < Info.UIScale.Min or newValue > Info.UIScale.Max then
        return
    end
    return true
end

local function verifyKeybind(newValue: unknown): boolean?
    if newValue ~= Enum.KeyCode.Unknown then
        if typeof(newValue) ~= "EnumItem" then
            return
        end
        if newValue.EnumType ~= Enum.KeyCode then
            return
        end
        if
            (newValue.Value < 34 or newValue.Value > 127)
            and (newValue.Value < 303 or newValue.Value > 308)
            and (newValue.Value < 1000 or newValue.Value > 1017)
        then
            return
        end
    end
    return true
end

return {
    MusicVolume = verifyVolume,
    SoundVolume = verifyVolume,
    AmbientVolume = verifyVolume,
    UIScale = verifyUIScale,
    Keybind = verifyKeybind
}
