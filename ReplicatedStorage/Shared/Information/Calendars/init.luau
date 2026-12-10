local output = {}

for _, module in script:GetChildren() do
    local success, calendarData = pcall(require, module)
    if not success then
        warn(calendarData)
    else
        output[module.Name] = calendarData
    end
end

return output
