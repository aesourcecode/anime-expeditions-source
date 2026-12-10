-- Presentation-only copy and sizing; trial rules and sheet descriptions stay unchanged.
local TrialCopy = {}

local redundantDescriptions = {
    ["win moon blades trial"] = true,
    ["win the original unit trial"] = true
}

function TrialCopy.GetPresentation(options, selectedTrial)
    local selectedOption
    for _, option in options do
        if option.TrialUnit == selectedTrial then
            selectedOption = option
            break
        end
    end
    selectedOption = selectedOption or options[1]

    local notice
    if not selectedOption then
        notice = "No trials available"
    elseif selectedOption.Available == false then
        notice = selectedOption.UnavailableMessage or "Trial unavailable"
    else
        local description = selectedOption.Description
        if type(description) == "string" then
            local normalized = description:lower():gsub("[%p]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
            if normalized ~= "" and not redundantDescriptions[normalized] then
                notice = description
            end
        end
    end

    local hasTabs = #options > 1
    local headerHeight = 60
    if hasTabs or notice then
        -- Native Menu.HeaderFooter starts at 60 and ends 8 units before the body.
        headerHeight = 68 + 8
        if hasTabs then
            headerHeight += 60
        end
        if notice then
            headerHeight += 32
        end
        if hasTabs and notice then
            headerHeight += 8
        end
    end

    return {
        HasTabs = hasTabs,
        Notice = notice,
        HeaderHeight = headerHeight
    }
end

return table.freeze(TrialCopy)
