local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local localPlayer = Players.LocalPlayer

local TWEEN_HEIGHT = 0.5
local TWEEN_SPEED = 2

local function updateActionText(portalModel: Model, partyReplica: ReplicaClient.Replica)
    local players = partyReplica.Data.Players or {}
    if table.find(players, localPlayer) then
        portalModel:SetAttribute("ActionText", "View Party")
    else
        local maxPlayers = partyReplica.Data.MaxPlayers or 1
        local playerCount = #players
        local suffix = if maxPlayers == 1 then "" else "s"
        portalModel:SetAttribute("ActionText", `{playerCount}/{maxPlayers} Player{suffix}`)
    end
end

local function createPortalModel(replica: ReplicaClient.Replica): Model
    local portalName = replica.Data.PortalName
    local providedAsset: Model = AssetLoader:GetAsset(portalName, nil, "Portal")

    if not providedAsset then
        return
    end
    if not next(replica) then
        return
    end

    local origin = replica.Data.CFrame or CFrame.new()
    local offset = CFrame.new(0, 0, -3)
    local pivotCFrame = origin * offset

    local portalModel = providedAsset:Clone()
    local displayName = Information:GetAssetDisplayName(portalName)
    portalModel:SetAttribute("ObjectText", displayName)
    portalModel:SetAttribute("ActionText", "Join Portal")

    portalModel:AddTag("Interactable")
    portalModel.PrimaryPart.Anchored = true
    portalModel.Parent = game.Workspace.Portals

    portalModel:PivotTo(pivotCFrame)
    replica.Maid:Add(portalModel)

    local phase = math.random() * math.pi * 2
    replica.Maid:Add(RunService.Heartbeat:Connect(function()
        local bobOffset = math.sin(os.clock() * TWEEN_SPEED + phase) * TWEEN_HEIGHT
        portalModel:PivotTo(pivotCFrame * CFrame.new(0, bobOffset, 0))
    end))

    -- Bind party data to ActionText
    local thread = task.spawn(function()
        local partyId = replica.Data.PartyId
        if not partyId then
            return
        end

        local partyReplica, a, b: ReplicaClient.Replica = Nodes.PARTY_WAIT_FOR_REPLICA_BY_ID:InvokeSelf(partyId)
        updateActionText(portalModel, partyReplica)

        replica.Maid:Add(partyReplica:OnChange(function(_, path: { any })
            if path[1] == "Players" or path[1] == "MaxPlayers" then
                updateActionText(portalModel, partyReplica)
            end
        end))
    end)

    -- Replica's maid don't support threads :ricky:
    replica.Maid:Add(function()
        pcall(task.cancel, thread)
    end)

    Nodes.PORTAL_SETUP_DISPLAY:FireSelf(portalModel, replica)

    return portalModel
end

local function interactPortal(replica: ReplicaClient.Replica)
    local partyId = replica.Data.PartyId
    local partyReplica = Nodes.PARTY_GET_CURRENT_REPLICA:InvokeSelf()

    if partyReplica and partyReplica.Id == partyId then
        Nodes.TOGGLE_MENU:FireSelf("Play", true)
    else
        replica:FireServer("Join")
    end
end

ReplicaClient.OnNew("LobbyPortal", function(replica: ReplicaClient.Replica)
    local portalModel = createPortalModel(replica)
    if not next(replica) then
        return
    end

    Nodes.ADD_INTERACT_CALLBACK:FireSelf(portalModel, function()
        interactPortal(replica)
    end)
end)
