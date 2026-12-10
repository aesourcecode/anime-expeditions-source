local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local Components = {
    GameUnitDrag = require(FusionPackage.Components.Game.GameUnitDrag),
    GameUnitRelocate = require(FusionPackage.Components.Game.GameUnitRelocate)
}

local scope = scoped(Fusion, State, Components)

local function sendRequest(requestName: string, gameUnitId: string, ...)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if not replica then
        return
    end

    replica:FireServer(requestName, gameUnitId, ...)
end

scope:GameUnitDrag({})
scope:GameUnitRelocate({
    OnRelocateUnit = function(...)
        sendRequest("RelocateUnit", ...)
    end
})
