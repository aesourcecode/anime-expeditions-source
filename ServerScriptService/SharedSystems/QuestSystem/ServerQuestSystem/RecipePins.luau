local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local RateLimit = require("@packages/ReplicaShared").RateLimit
local rateLimit = RateLimit.New(4)

return function(player: Player, request, pinned)
    if not rateLimit:CheckRate(player) then
        return
    end
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass.Replica then
        return
    end

    local replica = playerClass.Replica
    local output, message = RecipePins.Update(
        replica.Data.PinnedRecipes or {},
        request,
        pinned,
        Information,
        replica.Data.UnitData or {},
        os.time()
    )
    if output then
        replica:Set({ "PinnedRecipes" }, output)
    elseif message then
        playerClass:SendWarning(message)
    end
end
