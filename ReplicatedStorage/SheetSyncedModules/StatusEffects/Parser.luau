local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

local infoKeys = {
    ["Rewind Speed"] = "RewindSpeed",
    ["Display Name"] = "DisplayName",
    ["DMG Scaling"] = "Scaling",
    ["Decayed DMG Scaling"] = "DecayedDamageScaling",
    ["DOT Duration (seconds)"] = "Duration",
    ["Ticks"] = "Ticks",
    ["Cooldown"] = "Cooldown",
    ["ApplyCap"] = "ApplyCap",
    ["Speed Scaling"] = "SpeedScaling",
    ["Stun"] = "Stun",
    ["Reverse"] = "Reverse",
    ["Tags"] = "Tags",
    ["Icon"] = "Icon",
    ["Gradient Output"] = "Gradient",
    ["Lockouts"] = "Lockouts"
}

local function addEffectInfo(info, newInfo)
    local effectName = newInfo["Internal Name"]
    if not effectName then
        return
    end

    local effectInfo = info[effectName]
    if not effectInfo then
        effectInfo = {
            DisplayName = newInfo.DisplayName or effectName
        }
        info[effectName] = effectInfo
    end

    for sheetKey, sheetValue in newInfo do
        local infoKey = infoKeys[sheetKey] or sheetKey

        -- if sheetValue == 0 then sheetValue = nil end

        if infoKey == "Gradient" then
            sheetValue = Information:ParseSheetGradient(sheetValue)
        else
            sheetValue = Information:ParseSheetKey(newInfo, sheetKey)
        end

        if effectInfo[infoKey] ~= sheetValue then
            effectInfo[infoKey] = sheetValue
        end
    end

    if effectInfo.Tags and typeof(effectInfo.Tags) ~= "table" then
        effectInfo.Tags = { effectInfo.Tags }
    end

    if effectInfo.Lockouts and typeof(effectInfo.Lockouts) ~= "table" then
        effectInfo.Lockouts = { effectInfo.Lockouts }
    end
end

return function(data: { [string]: {} })
    local info = {}

    for _, effectInfo in data do
        addEffectInfo(info, effectInfo)
    end

    return info
end
