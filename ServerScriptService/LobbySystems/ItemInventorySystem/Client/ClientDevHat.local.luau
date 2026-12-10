local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

if not Information.DevHats:HasHat() then
    return
end

local Components = {
    PlayerSelectionPrompt = require(FusionPackage.Components.Prompts.PlayerSelection)
}

local scope = scoped(Fusion, State, Components)

Nodes.ADD_ITEM_USE_CALLBACK:InvokeSelf("DevHatGifter", function()
    scope:PlayerSelectionPrompt({
        OnSelect = function(player: Player)
            Nodes.GIFT_DEV_HAT:FireServer(player.UserId)
        end
    })
end)
