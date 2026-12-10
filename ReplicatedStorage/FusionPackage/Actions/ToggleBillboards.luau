local RunService = game:GetService("RunService")

return function(isEnabled: boolean, toToggle: { [BillboardGui]: any }?)
    if not RunService:IsRunning() then
        return
    end

    local toToggle = toToggle or {}

    if not next(toToggle) then
        for _, descendant: Instance in workspace:GetDescendants() do
            if not descendant:IsA("BillboardGui") then
                continue
            end

            if descendant:FindFirstAncestorWhichIsA("Bone") then
                continue
            end

            if descendant.Enabled then
                toToggle[descendant] = true
            end
        end
    end

    for billboardGui in toToggle do
        billboardGui.Enabled = isEnabled
    end

    return toToggle
end
