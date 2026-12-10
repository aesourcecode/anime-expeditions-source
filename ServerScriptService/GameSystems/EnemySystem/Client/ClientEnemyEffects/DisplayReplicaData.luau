local HTTP = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local Order = {
    Health = -1,
    MaxHealth = -2
}

local Cleanups = {}

local function formatValue(text: string | {}): string
    return typeof(text) == "string" and text or HTTP:JSONEncode(text)
end

local function createInformationGUI(enemy: Model, enemyReplica: {}): BillboardGui
    local billboardGui = Instance.new("BillboardGui", enemy.PrimaryPart)
    billboardGui.AlwaysOnTop = true
    billboardGui.Size = UDim2.fromScale(4, 4)
    billboardGui.SizeOffset = Vector2.new(0, 1.2)

    local mainFrame = Instance.new("Frame", billboardGui)
    mainFrame.Size = UDim2.fromScale(1, 1)
    mainFrame.BackgroundTransparency = 0.7
    mainFrame.BackgroundColor3 = Color3.new(0, 0, 0)

    local layout = Instance.new("UIListLayout", mainFrame)
    layout.VerticalFlex = Enum.UIFlexAlignment.Fill
    layout.HorizontalFlex = Enum.UIFlexAlignment.Fill
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local data = table.clone(enemyReplica.Data)
    data.EnemyId = tostring(enemyReplica.Id)

    for key, value in data do
        local valueFrame = Instance.new("Frame", mainFrame)
        valueFrame.BackgroundTransparency = 1
        valueFrame.Size = UDim2.fromScale(1, 0.1)
        valueFrame.LayoutOrder = Order[key] or 0

        local layout = Instance.new("UIListLayout", valueFrame)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.FillDirection = Enum.FillDirection.Horizontal

        local keyTextLabel = Instance.new("TextLabel", valueFrame)
        keyTextLabel.Size = UDim2.fromScale(0.5, 1)
        keyTextLabel.BackgroundTransparency = 1
        keyTextLabel.TextScaled = true
        keyTextLabel.TextWrapped = true
        keyTextLabel.TextTransparency = 0
        keyTextLabel.TextColor3 = Color3.new(0, 0.827451, 0.0705882)
        keyTextLabel.Text = key

        local valueTextLabel = Instance.new("TextLabel", valueFrame)
        valueTextLabel.Size = UDim2.fromScale(0.5, 1)
        valueTextLabel.BackgroundTransparency = 1
        valueTextLabel.TextScaled = true
        valueTextLabel.TextWrapped = true
        valueTextLabel.TextTransparency = 0
        valueTextLabel.TextColor3 = Color3.new(0, 0.827451, 0.0705882)

        valueTextLabel.Text = formatValue(value)

        enemyReplica:OnChange(function(_, path: { any }, newValue)
            local changed = false
            for _, pathKey in path do
                if pathKey == key then
                    changed = true
                    break
                end
            end

            if not changed then
                return
            end
            valueTextLabel.Text = formatValue(enemyReplica.Data[key])
        end)
    end

    return billboardGui
end

local function onClick(newInstance, enemyReplica)
    if not newInstance then
        return
    end

    if Cleanups[newInstance] then
        Cleanups[newInstance]:Destroy()
        return
    end

    local newMaid = Maid.new()
    local newGUI = createInformationGUI(newInstance, enemyReplica, newMaid)

    newMaid:Add(newGUI)
    newMaid:Add(function()
        Cleanups[newInstance] = nil
    end)

    enemyReplica.Maid:Add(newMaid)
    Cleanups[newInstance] = newMaid
end

return function(enemyModel, replica)
    if not Information:IsTestPlace() then
        return
    end
    local conn = Nodes.ADD_CLICK_CALLBACK:InvokeSelf(enemyModel, function()
        onClick(enemyModel, replica)
    end)
    replica.Maid:Add(conn)
end
