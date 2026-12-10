local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = require(Shared:WaitForChild("Utils"))
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")

return function(context, executor: Player, targetUserId: number)
    local character = executor.Character
    if not character then
        return "Character not found."
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return "Humanoid not found."
    end

    local success, description = pcall(function()
        return Players:GetHumanoidDescriptionFromUserIdAsync(tonumber(targetUserId))
    end)

    if not success then
        return "Unable to load humanoid description."
    end

    local success = pcall(function()
        humanoid:ApplyDescriptionAsync(description)
    end)

    if not success then
        return "Unable to apply description. Try again."
    end

    if character:FindFirstChild("AccessoryFolder") then
        character:FindFirstChild("AccessoryFolder"):Destroy()
    end
    Utils:FixAccessories(humanoid)

    local nameSuccess, userInfo = pcall(function()
        return UserService:GetUserInfosByUserIdsAsync({ tonumber(targetUserId) })
    end)

    if nameSuccess and userInfo and userInfo[1] then
        executor:SetAttribute("MorphDisplayName", userInfo[1].DisplayName)
    end

    return "Applied."
end
