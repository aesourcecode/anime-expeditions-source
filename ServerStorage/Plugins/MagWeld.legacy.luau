-- Toolbar
local toolbar = plugin:CreateToolbar("MagWeld")
local button = toolbar:CreateButton("MagWeld", "Weld selected Model1 to Model2", "")

local function weldModel(model1: Model, model2: Model)
    local FALLBACK_DISTANCE = 1
    local fallbackPart = model2:FindFirstChild("Torso") or model2:FindFirstChild("UpperTorso")
    if not fallbackPart then
        warn("Model2 has no Torso or UpperTorso")
        return
    end

    local weldFolder = model1:FindFirstChild("WeldFolder")
    if not weldFolder then
        weldFolder = Instance.new("Folder")
        weldFolder.Name = "WeldFolder"
        weldFolder.Parent = model1
    end
    weldFolder:ClearAllChildren()

    for _, part in model1:GetDescendants() do
        if not part:IsA("BasePart") then
            continue
        end

        local closestPart = nil
        local closestMag = math.huge

        for _, otherPart in model2:GetChildren() do
            if not otherPart:IsA("BasePart") then
                continue
            end

            if otherPart.Name == "HumanoidRootPart" then
                continue
            end

            local mag = (otherPart.Position - part.Position).Magnitude
            if mag < closestMag then
                closestMag = mag
                closestPart = otherPart
            end
        end

        if not closestPart or closestMag > FALLBACK_DISTANCE then
            closestPart = fallbackPart
        end

        if closestPart then
            local weld = Instance.new("WeldConstraint")
            weld.Name = closestPart.Name
            weld.Part0 = closestPart
            weld.Part1 = part
            weld.Parent = weldFolder
        end
    end
end

button.Click:Connect(function()
    local selection = game:GetService("Selection"):Get()

    for _, model in selection do
        if not model:IsA("Model") then
            continue
        end

        local toWeld = model:FindFirstChild("ToWeld")
        if not toWeld then
            continue
        end
        weldModel(toWeld, model)
    end
end)
