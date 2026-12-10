local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Unit = {}

Unit.CategoryInfo = {
    DisplayName = "Unit",

    Repeatable = false,
    DataRequired = true,
    ObtainmentSearch = "Quest",
    ObtainmentQuestRequired = false
}

Unit.Quests = {}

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

    Unit.Quests[module.Name] = result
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
        Nodes.LOAD_QUEST_CATEGORY:FireSelf(script.Name, Unit)
        pendingUpdate = false
    end)
end)

return Unit
