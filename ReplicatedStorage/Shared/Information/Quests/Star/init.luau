local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Star = {}

Star.CategoryInfo = {
    DisplayName = "Star",
    Repeatable = false,
    DataRequired = false,
    HideFromMenu = true,
    PinDisabled = true
}

Star.Quests = {}

local function load(module)
    if not module:IsA("ModuleScript") then
        return
    end

    local s, result = pcall(function()
        return require(module)
    end)

    if not s then
        warn(result)
    end

    if typeof(result) == "table" then
        Star.Quests[module.Name] = result
    elseif typeof(result) == "function" then
        result(Star.Quests)
    end
end

for i, module in script:GetChildren() do
    load(module)
end

local pendingUpdate = false
script.ChildAdded:Connect(function(module)
    load(module)
    if pendingUpdate then
        return
    end
    pendingUpdate = true

    task.defer(function()
        Nodes.LOAD_QUEST_CATEGORY:FireSelf(script.Name, Star)
        pendingUpdate = false
    end)
end)

return Star
