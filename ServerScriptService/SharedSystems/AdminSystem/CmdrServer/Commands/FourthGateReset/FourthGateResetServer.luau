local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(_context, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    local activations = table.clone(playerClass:Get({ "ItemActivations" }) or {})
    if activations[Rules.Item] == nil then
        return `{player.Name} has no 4th Gate run`
    end

    activations[Rules.Item] = nil
    playerClass:Set({ "ItemActivations" }, activations)
    return "success"
end
