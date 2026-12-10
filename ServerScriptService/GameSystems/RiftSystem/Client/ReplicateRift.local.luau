local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")

local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Information = require(Shared:WaitForChild("Information"))
local KaijuRiftFlight = require(Shared:WaitForChild("KaijuRiftFlight"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local TutorialHUD = require(Shared:WaitForChild("Information"):WaitForChild("TutorialHUD"))
local scoped = Fusion.scoped
local peek = Fusion.peek
local localPlayer = Players.LocalPlayer

local TWEEN_HEIGHT = 0.5
local TWEEN_SPEED = 2

local Components = {
    TutorialStep = require(FusionPackage.Components.Processors.TutorialStep)
}

local scope = scoped(Fusion, State, Components)
local tutorialStatus = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Status")
local tutorialStep = scope:TutorialStep()

-- Same reveal check the HUD uses. Rifts without a TutorialReveal key always show; gated
-- ones stay hidden until the player's data loads, so a new player doesn't glimpse them on
-- join.
local function isRevealed(replica: ReplicaClient.Replica): boolean
    local revealKey = replica.Data.TutorialReveal
    if revealKey == nil then
        return true
    end
    return peek(tutorialStatus) ~= nil and TutorialHUD.IsRevealed(peek(tutorialStep), revealKey)
end

local function updateActionText(portalModel: Model, replica: ReplicaClient.Replica)
    local promptPart = portalModel:FindFirstChild("ProximityPromptPart") or portalModel
    if replica.Data.ActionText then
        promptPart:SetAttribute("ActionText", replica.Data.ActionText)
        return
    end

    local players = replica.Data.Players or {}
    if table.find(players, localPlayer) then
        promptPart:SetAttribute("ActionText", "Joined")
    else
        local maxPlayers = replica.Data.MaxPlayers or 1
        local playerCount = #players
        local suffix = if maxPlayers == 1 then "" else "s"
        promptPart:SetAttribute("ActionText", `{playerCount}/{maxPlayers} Player{suffix}`)
    end
end

local function updateActive(portalModel: Model, replica: ReplicaClient.Replica)
    local startedAt = replica.Data.ArrivalStartedAt
    local isArriving = startedAt and workspace:GetServerTimeNow() < startedAt + (replica.Data.ArrivalDuration or 0)
    local revealed = isRevealed(replica)
    portalModel.Parent = if revealed and (replica.Data.IsActive or isArriving) then workspace else nil
    local promptPart = portalModel:FindFirstChild("ProximityPromptPart") or portalModel

    if revealed and replica.Data.IsActive then
        promptPart:AddTag("Interactable")
    else
        promptPart:RemoveTag("Interactable")
    end
end

local function createPortalModel(replica: ReplicaClient.Replica): Model
    local riftName = replica.Data.RiftName
    local providedAsset: Model = AssetLoader:GetAsset(riftName, nil, "Rift")

    if not providedAsset then
        return
    end
    if not next(replica) then
        return
    end

    local origin = replica.Data.SpawnCFrame or CFrame.new()
    local offset = CFrame.new(0, 0, 0)
    local pivotCFrame = origin * offset

    local portalModel = providedAsset:Clone()
    local promptPart = portalModel:FindFirstChild("ProximityPromptPart") or portalModel

    local displayName = replica.Data.ObjectText or Information:GetAssetDisplayName(riftName)
    if displayName == "" or displayName == riftName then
        displayName = Information.Maps:GetMapDisplayName(riftName)
    end
    promptPart:SetAttribute("ObjectText", displayName)
    promptPart:SetAttribute("ActionText", "Join Rift")

    portalModel.PrimaryPart.Anchored = true
    updateActive(portalModel, replica)

    portalModel:PivotTo(pivotCFrame)
    replica.Maid:Add(portalModel)

    if riftName == "KaijuEventRift" and replica.Data.ArrivalStartedAt then
        KaijuRiftFlight.Start(portalModel, origin, replica.Data.ArrivalStartedAt, replica.Maid)
    else
        local phase = math.random() * math.pi * 2
        replica.Maid:Add(RunService.Heartbeat:Connect(function()
            if not portalModel.Parent then
                return
            end
            local bobOffset = math.sin(os.clock() * TWEEN_SPEED + phase) * TWEEN_HEIGHT
            portalModel:PivotTo(pivotCFrame * CFrame.new(0, bobOffset, 0))
        end))
    end

    -- Bind rift data to ActionText / visibility
    updateActionText(portalModel, replica)
    replica.Maid:Add(replica:OnChange(function(_, path: { any })
        if path[1] == "Players" or path[1] == "MaxPlayers" then
            updateActionText(portalModel, replica)
        elseif path[1] == "IsActive" then
            updateActive(portalModel, replica)
        end
    end))

    -- Portals appear as soon as the tutorial reaches the reveal step, without a rejoin.
    local portalScope = scope:innerScope()
    replica.Maid:Add(function()
        portalScope:doCleanup()
    end)
    local function refresh()
        updateActive(portalModel, replica)
    end
    portalScope:Observer(tutorialStatus):onChange(refresh)
    portalScope:Observer(tutorialStep):onChange(refresh)

    Nodes.PORTAL_SETUP_DISPLAY:FireSelf(portalModel, replica)

    return portalModel
end

local function interactPortal(replica: ReplicaClient.Replica)
    if not replica.Data.IsActive or not isRevealed(replica) then
        return
    end
    if table.find(replica.Data.Players or {}, localPlayer) then
        return
    end
    replica:FireServer("EnterRift")
end

ReplicaClient.OnNew("RiftPortal", function(replica: ReplicaClient.Replica)
    local portalModel = createPortalModel(replica)
    if not portalModel or not next(replica) then
        return
    end

    local promptPart = portalModel:FindFirstChild("ProximityPromptPart") or portalModel

    Nodes.ADD_INTERACT_CALLBACK:FireSelf(promptPart, function()
        interactPortal(replica)
    end)
end)
