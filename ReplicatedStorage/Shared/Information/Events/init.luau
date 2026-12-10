export type Event = typeof(require(script.BannerBlitz))

local output = {}

for _, module in script:GetChildren() do
    if module:HasTag("Disabled") then
        continue
    end

    local success, eventInfo = pcall(require, module)
    if not success then
        warn(eventInfo)
    else
        output[module.Name] = eventInfo
    end
end

return output
