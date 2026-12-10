local RunService = game:GetService("RunService")

-- Redirect action into Node invoke, which will yield until TopBar is initialized
return function(isEnabled: boolean, toToggle: { [Highlight]: any }?)
    if not RunService:IsRunning() then
        return
    end

    local toToggle = toToggle or {}

    if not next(toToggle) then
        for _, descendant: Highlight in workspace:QueryDescendants("Highlight") do
            if not descendant.Enabled then
                continue
            end
            toToggle[descendant] = true
        end
    end

    for highlight: Highlight in toToggle do
        highlight.Enabled = isEnabled
    end

    return toToggle
end
