local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local scope = scoped(Fusion, State)

local function sendRequest(requiredGamemode: string?, requestName: string, ...)
    local gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()
    if not gameReplica then
        return
    end
    if requiredGamemode and gameReplica.Data.Parameters.Gamemode ~= requiredGamemode then
        return
    end

    gameReplica:FireServer(requestName, ...)
end
Nodes.SEND_GAME_REQUEST:Connect(sendRequest)

local function receiveRequest(action: string, ...)
    Actions[action](...)
end
Nodes.CLIENT_ACTION:Connect(receiveRequest)

scope:BindAction("Game_SetYen", function(amount: number)
    sendRequest(nil, "SetYen", amount)
end)

scope:BindAction("VillainInvasion_SelectFaction", function(...: string)
    sendRequest("VillainInvasion", "SelectFaction", ...)
end)

scope:BindAction("Expedition_Continue", function(...: string)
    sendRequest("Expedition", "Continue", ...)
end)
scope:BindAction("Expedition_Extract", function(...: string)
    sendRequest("Expedition", "Extract", ...)
end)
scope:BindAction("Expedition_PickupOrb", function(...: string)
    sendRequest("Expedition", "PickupOrb", ...)
end)
scope:BindAction("Expedition_SetNodeQueue", function(...: string)
    sendRequest("Expedition", "SetNodeQueue", ...)
end)
scope:BindAction("SendGameRequest", function(...: string)
    sendRequest(nil, ...)
end)
