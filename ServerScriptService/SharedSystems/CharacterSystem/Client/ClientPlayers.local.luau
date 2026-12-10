local PlayersService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local hideMaid = Maid.new()
local hiddenModels = {}
local localPlayer = game.Players.LocalPlayer

local blackList = {
    "Weld",
    "WeldConstraint",
    "Motor6D",
    "Script",
    "LocalScript",
    "Humanoid",
    "Animator",
    "Attachment",
    "Animation"
}

local function getProperty(obj: any, propertyName: string)
    if table.find(blackList, obj.ClassName) then
        return
    end

    local success, result = pcall(function()
        return obj[propertyName]
    end)

    return success and result
end

local function hidePart(obj)
    local transparency = getProperty(obj, "Transparency")
    local enabled = getProperty(obj, "Enabled")

    if transparency and typeof(transparency) == "number" then
        obj.LocalTransparencyModifier = 1
        hideMaid:Add(function()
            if not obj or not obj.Parent then
                return
            end
            obj.LocalTransparencyModifier = 0
        end)
    end

    if enabled and typeof(enabled) == "boolean" then
        obj.Enabled = false
        hideMaid:Add(function()
            if not obj or not obj.Parent then
                return
            end
            obj.Enabled = enabled
        end)
    end
end

local function hideModel(model: Model)
    if hiddenModels[model] then
        return
    end
    hiddenModels[model] = true
    model:AddTag("ModelHidden")

    for _, obj in model:GetDescendants() do
        hidePart(obj)
    end

    hideMaid:Add(model.DescendantAdded:Connect(function(obj)
        hidePart(obj)
    end))

    hideMaid:Add(function()
        hiddenModels[model] = nil
        model:RemoveTag("ModelHidden")
    end)
end

local function hidePlayers()
    hideMaid:Destroy()

    local characters = game.Workspace:WaitForChild("Players")
    local followers = game.Workspace:WaitForChild("UnitFollowers")

    for _, character in characters:GetChildren() do
        local player = PlayersService:GetPlayerFromCharacter(character)
        if player == localPlayer then
            continue
        end
        hideModel(character)

        hideMaid:Add(characters.ChildAdded:Connect(function(model)
            hideModel(model)
        end))
    end

    for _, follower in followers:GetChildren() do
        local owner = follower:FindFirstChild("Owner")
        if owner == localPlayer then
            continue
        end
        hideModel(follower)

        hideMaid:Add(followers.ChildAdded:Connect(function(model)
            hideModel(model)
        end))
    end
end

local function showPlayers()
    hideMaid:Destroy()
end

Nodes.HIDE_PLAYERS:Connect(hidePlayers)
Nodes.SHOW_PLAYERS:Connect(showPlayers)
