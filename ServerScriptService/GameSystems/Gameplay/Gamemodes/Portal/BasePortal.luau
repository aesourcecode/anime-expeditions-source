local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local Portals = require(ReplicatedStorage.Shared.Information.Portals)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local PortalPromptClass = require(ServerScriptService.SharedSystems.PortalSystem.ServerPortalSystem.PortalPromptClass)

export type Parameters = GameClass.Parameters & {
    PortalID: string?,
    PortalData: Portals.PortalData?,
    PortalOwnerUserId: number?,
    Modifiers: { [string]: any }?,
    Resistances: { [string]: number }?
}

type Connection = typeof((nil :: GameClass.Class).GameStarted:Connect(function() end))
type PlayerRemovingConnect = (unknown, (Player) -> ()) -> Connection

local Portal = {}
Portal.__index = Portal

type Portal = typeof(setmetatable(
    {} :: {
        PendingPortalOptions: { [Player]: { { Portals.PortalData } } },
        AutoPortalSelection: {
            AttemptID: string,
            PortalID: string,
            Asset: string,
            Owner: Player?,
            PendingPlayers: { [Player]: boolean },
            SelectedPortalID: string?,
            Ready: boolean?,
            Started: boolean?
        }?
    },
    Portal
))
export type Class = Portal & GameClass.Class

function Portal.new(params: Parameters?): Class
    local self = setmetatable(GameClass.new(params) :: any, Portal) :: Class
    setmetatable(Portal, GameClass)

    self:SetParametersFromPortal()
    self:UpdateMapData()

    -- Track players' pending portals
    self.PendingPortalOptions = {}

    -- If player left with pending portals, auto select all portals
    (self.GamePlayerRemoving.Connect :: PlayerRemovingConnect)(self.GamePlayerRemoving, function(player: Player)
        local selection = self.AutoPortalSelection
        if selection then
            selection.PendingPlayers[player] = nil
            if selection.Owner == player then
                self.AutoPortalSelection = nil
            else
                task.defer(function()
                    if next(self) then
                        self:TryAutoPortalSelection(selection)
                    end
                end)
            end
        end
        local pendingPortals = self.PendingPortalOptions[player]
        if not pendingPortals then
            return
        end

        self.PendingPortalOptions[player] = nil

        local playerClass = PlayerClasses[player]
        for _, options in pendingPortals do
            local defaultOption = options[1]
            playerClass:AddPortalData(defaultOption)
        end
        table.clear(pendingPortals)
    end)

    -- Remove a portal life on game start
    self.GameStarted:Connect(function()
        self.AutoPortalSelection = nil
        self:RemovePortalLife()
    end)

    -- If host loaded in later, re-set parameters to ensure correct portal data is loaded
    self.HostChanged:Connect(function(player: Player)
        self:SetParametersFromPortal()
        self:UpdateMapData()
    end)

    -- If portal augmented in pre-game, update parameters
    self.Maid:GiveTask(Nodes.PORTAL_CHANGED:Connect(function(portalId: string, owner: Player)
        local parameters = self:GetParameters()
        if parameters.PortalID ~= portalId then
            return
        end
        if parameters.PortalOwnerUserId ~= owner.UserId then
            return
        end

        self:SetParametersFromPortal()
    end))

    -- attempt to update path every wave
    local function tryUpdatePaths()
        self:TryUpdatePaths()
    end
    self.WaveStarted:Connect(tryUpdatePaths)
    self.GameCreated:Connect(tryUpdatePaths)
    self.MapClass.PathsLoaded:Connect(tryUpdatePaths)

    return self
end

-- not every portal may have different paths, so try to update if possible,
function Portal.TryUpdatePaths(self: Class)
    local parameters: Parameters = self:GetParameters()
    local portalData = parameters.PortalData
    local portalAsset = portalData and portalData.Asset
    if not portalAsset then
        return
    end

    local portalModule = script.Parent:FindFirstChild(portalAsset)
    local portalClass = portalModule and require(portalModule)
    if portalClass and portalClass.UpdatePaths then
        portalClass.UpdatePaths(self)
    end
end

-- Only allow starting if host joined, to ensure portal parameters are validated
function Portal.VerifyAllPlayersCanStart(self: Class): (boolean, string)
    local parameters: Parameters = self:GetParameters()
    local ownerUserId = parameters.PortalOwnerUserId
    local owner = Players:GetPlayerByUserId(ownerUserId)

    if not self:HasPlayer(owner) then
        return false, "Portal host hasn't connected yet!"
    end
    return true
end

function Portal.SetParametersFromPortal(
    self: Class,
    portalId: string?,
    portalData: Portals.PortalData?,
    ownerUserId: number?
): Parameters
    local parameters: Parameters = self:GetParameters()
    local portalData: Portals.PortalData = portalData or self:GetPortalData() or parameters.PortalData
    local portalId: string = portalId or parameters.PortalID
    local ownerUserId: number = ownerUserId or parameters.PortalOwnerUserId
    local queueData = Portals:GetQueueData(portalId, portalData, ownerUserId)
    if queueData then
        queueData.ExpeditionStage = parameters.ExpeditionStage
        queueData.ExpeditionHostUserId = parameters.ExpeditionHostUserId
    end
    self:SetParameters(queueData)
    self:SetResistances(parameters.Resistances)
end

function Portal.GetPortalOwner(self: Class): Player?
    local parameters: Parameters = self:GetParameters()
    local ownerUserId = parameters.PortalOwnerUserId

    for _, player in self:GetPlayers() do
        if player.UserId == ownerUserId then
            return player
        end
    end
    return self:GetHost() or self:GetPlayers()[1]
end

function Portal.GetPortalData(self: Class): Portals.PortalData?
    local parameters: Parameters = self:GetParameters()
    local portalOwner = self:GetPortalOwner()
    local playerClass = portalOwner and PlayerClasses[portalOwner]

    if not playerClass or not parameters.PortalID then
        return
    end
    return playerClass:Get({ "PortalData", parameters.PortalID })
end

function Portal.GetModifiers(self: Class): { [string]: any }
    local parameters: Parameters = self:GetParameters()
    local modifiers = GameClass.GetModifiers(self)
    return TableUtils.Merge(modifiers, parameters.Modifiers or {})
end

function Portal.GetResistances(self: Class): { [string]: number }
    local parameters: Parameters = self:GetParameters()
    local resistances = GameClass.GetResistances(self)
    return TableUtils.Merge(resistances, parameters.Resistances or {})
end

function Portal.SetPortalID(self: Class, portalOwner: Player, portalId: string)
    local playerClass = PlayerClasses[portalOwner]
    local portalData = playerClass:GetPortalData(portalId)
    if not portalData then
        return
    end

    self.StopGameActions = true
    self:SetParametersFromPortal(portalId, portalData, portalOwner.UserId)

    local oldStartingYen = self.Settings.StartingYen

    local portalAsset = portalData.Asset
    local portalModule = script.Parent:FindFirstChild(portalAsset)
    local portalClass = portalModule and require(portalModule)
    local startingYen = portalClass and portalClass.Settings and portalClass.Settings.StartingYen
    self.Settings.StartingYen = startingYen or GameClass.DefaultSettings.StartingYen

    self:UpdateMapData()
    self:Restart()
end

function Portal.GetTierScaling(self: Class): number
    local parameters: Parameters = self:GetParameters()
    local portalData = parameters.PortalData
    local tier = portalData and portalData.Tier or 1
    local baseTier = Information.Portals:GetPortalBaseTier(portalData.Asset)

    local tierScaling = self.Scaling.TierScaling or {}
    local indexOffset = tierScaling[3] or 1
    return tierScaling[1] ^ (math.max(tier, baseTier) - indexOffset)
end

function Portal.GetAugmentScaling(self: Class): number
    local parameters: Parameters = self:GetParameters()
    local portalData = parameters.PortalData
    local augment = portalData and portalData.Augment or 0

    local augmentScaling = self.Scaling.AugmentScaling or {}
    local scaleFactor = augmentScaling[2] or 0
    return augmentScaling[1] + (scaleFactor * augment)
end

function Portal.GetHealthScaling(self: Class, wave: number?): number
    local baseScaling = GameClass.GetHealthScaling(self, wave)
    local tierScaling = self:GetTierScaling()
    local augmentScaling = self:GetAugmentScaling()
    return baseScaling * tierScaling * augmentScaling
end

function Portal.UpdateScaling(self: Class, parameters: Parameters?)
    local parameters = parameters or self:GetParameters()
    local portalData = parameters.PortalData
    local tier = portalData and portalData.Tier or 1

    local modifiedParameters = table.clone(parameters)
    modifiedParameters.MapName = portalData.Asset
    modifiedParameters.ActName = tier
    return GameClass.UpdateScaling(self, modifiedParameters)
end

function Portal.UpdateMapData(self: Class, parameters: Parameters?)
    local parameters = parameters or self:GetParameters()
    local portalData = parameters.PortalData

    local modifiedParameters = table.clone(parameters)
    modifiedParameters.MapName = portalData.Asset
    return GameClass.UpdateMapData(self, modifiedParameters)
end

function Portal.RemovePortalLife(self: Class): {}
    local parameters: Parameters = self:GetParameters()
    local portalOwner = self:GetPortalOwner()
    local playerClass = portalOwner and PlayerClasses[portalOwner]

    if not playerClass or not parameters.PortalID then
        return
    end

    local portalData = self:GetPortalData()
    if typeof(portalData) ~= "table" then
        return
    end

    local losses = (portalData.Losses or 0) + 1
    playerClass:Set({ "PortalData", parameters.PortalID, "Losses" }, losses)

    -- Update replicated data first, to properly update client life counters
    self:SetParametersFromPortal()

    if losses >= Portals.Lives then
        local displayName = Information:GetAssetDisplayName(parameters.PortalData.Asset)

        playerClass:RemovePortal(parameters.PortalID)
        playerClass:SendWarning(`Your {displayName} has disappeared...`)
    end
end

function Portal.HandleEndResult(self: Class, isVictory: boolean, endInfo: {}?): {}
    local finalEndInfo = GameClass.HandleEndResult(self, isVictory, endInfo)
    local parameters: Parameters = self:GetParameters()
    local portalOwner = self:GetPortalOwner()
    local playerClass = portalOwner and PlayerClasses[portalOwner]

    if not playerClass or not parameters.PortalID then
        return finalEndInfo
    end

    if isVictory then
        playerClass:RemovePortal(parameters.PortalID)
        return finalEndInfo
    end

    local portalData = self:GetPortalData()
    if typeof(portalData) ~= "table" then
        return finalEndInfo
    end
    return finalEndInfo
end

function Portal.GetCompletionParameters(self: Class, player: Player): Parameters
    local parameters = self:GetParameters()
    local portalData = parameters.PortalData

    return TableUtils.Merge(parameters, {
        IsHost = parameters.PortalOwnerUserId == player.UserId,
        MapName = portalData.Asset,
        ActName = tostring(portalData.Tier)
    })
end

-- Extend GameClass.GetStageRewards to remove direct portal drops, since they are handled
-- separately.
function Portal.GetStageRewards(self: Class, player: Player): { Types.RewardEntry }
    local baseRewards = GameClass.GetStageRewards(self, player)
    local strippedRewards = TableUtils.Copy(baseRewards, true)
    local toRemove = {}

    for _, rewardEntry: Types.RewardEntry in strippedRewards do
        local asset = rewardEntry.Asset
        local assetType = Information:GetAssetType(asset)
        if assetType ~= "Portal" then
            continue
        end

        table.insert(toRemove, rewardEntry)
    end
    for _, rewardEntry: Types.RewardEntry in toRemove do
        local index = table.find(strippedRewards, rewardEntry)
        if index then
            table.remove(strippedRewards, index)
        end
    end
    return strippedRewards
end

-- Track this attempt before reward cutscenes start yielding for selections.
function Portal.HandleRewards(self: Class, isVictory: boolean, endInfo: {}?)
    self.AutoPortalSelection = nil
    if isVictory then
        local parameters = self:GetParameters()
        local owner = self:GetPortalOwner()
        if owner and owner.UserId == parameters.PortalOwnerUserId then
            local pendingPlayers = {}
            for _, player in self:GetPlayers() do
                pendingPlayers[player] = true
            end
            self.AutoPortalSelection = {
                AttemptID = self.AttemptID,
                PortalID = parameters.PortalID,
                Asset = parameters.PortalData.Asset,
                Owner = owner,
                PendingPlayers = pendingPlayers
            }
        end
    end
    return GameClass.HandleRewards(self, isVictory, endInfo)
end

function Portal.TryAutoPortalSelection(self: Class, selection)
    if self.AutoPortalSelection ~= selection then
        return
    end
    if self.AttemptID ~= selection.AttemptID then
        return
    end
    if not selection.Ready or selection.Started then
        return
    end
    if next(selection.PendingPlayers) then
        return
    end
    if self:IsActive() or self.Result ~= true then
        return
    end

    local owner = selection.Owner
    if not owner or not self:HasPlayer(owner) or self:GetAnyHost() ~= owner then
        return
    end
    local parameters = self:GetParameters()
    if parameters.PortalID ~= selection.PortalID or parameters.PortalOwnerUserId ~= owner.UserId then
        return
    end
    local playerClass = PlayerClasses[owner]
    if not playerClass then
        return
    end
    if not playerClass:GetSettingValue("AutoNext") and not playerClass:GetSettingValue("AutoRetry") then
        return
    end
    if not self:IsRestartAllowed(owner) then
        return
    end

    local portalId = selection.SelectedPortalID
    local portalData = portalId and playerClass:GetPortalData(portalId)
    if not portalData or portalData.Asset ~= selection.Asset then
        return
    end
    if (portalData.Losses or 0) >= Portals.Lives then
        return
    end

    selection.Started = true
    self:SetPortalID(owner, portalId)
end

function Portal.HandleAuto(self: Class)
    if self.Result ~= true then
        return GameClass.HandleAuto(self)
    end
    local selection = self.AutoPortalSelection
    if not selection then
        return
    end
    selection.Ready = true
    self:TryAutoPortalSelection(selection)
end

function Portal.PromptPortalSelection(
    self: Class,
    player: Player,
    options: { Portals.PortalData }
): (Portals.PortalData?, string?)
    local gamePlayer = self:GetGamePlayer(player)
    local playerClass = gamePlayer.PlayerClass
    local thread = coroutine.running()

    local votePrompt = PortalPromptClass.new({
        Portals = options,
        VoteTime = 20
    })
    gamePlayer.Maid:GiveTask(votePrompt)

    votePrompt:AddPlayer(player)
    votePrompt:OnCompleted(function(result: { number }?)
        local result = result or {}
        local portalIndex = result[1]
        local portalData = options[portalIndex] or options[1]
        local portalId
        if portalData then
            portalId = playerClass:AddPortalData(portalData)
        end
        coroutine.resume(thread, portalData, portalId)
    end)
    return coroutine.yield(thread)
end

-- Generates multiple portal data options, all with the specified asset and data
function Portal.GeneratePortalOptions(
    self: Class,
    player: Player,
    rewardEntry: Types.RewardEntry
): { Portals.PortalData }
    local options = {}

    for index = 1, 3 do
        local portalData = Nodes.PORTAL_CREATE:InvokeSelf(rewardEntry.Asset, rewardEntry.Data)
        if not portalData then
            continue
        end

        table.insert(options, portalData)
    end
    return options
end

-- Returns game's rewarded portal options, for player selection
function Portal.GetRewardPortals(self: Class, player: Player): { { Portals.PortalData } }
    local baseRewards = GameClass.GetStageRewards(self, player)
    local playerClass = PlayerClasses[player]
    local portalEntries = {}

    for _, rewardEntry: Types.RewardEntry in baseRewards do
        local asset = rewardEntry.Asset
        local assetType = Information:GetAssetType(asset)
        if assetType ~= "Portal" then
            continue
        end

        table.insert(portalEntries, rewardEntry)
    end

    -- Roll portal drops. If stage has a chance to drop an identical portal asset, assume
    -- this is the tier up drop. If drop succeeds, drop tiered up portal; else, drop
    -- identical tier.
    local parameters = self:GetParameters()
    local currentPortal = parameters.PortalData.Asset
    local currentTier = parameters.PortalData.Tier
    local portals = {}

    local isOwner = parameters.PortalOwnerUserId == player.UserId

    for _, rewardEntry: Types.RewardEntry in portalEntries do
        local resultEntry = playerClass:RollRewardEntry(rewardEntry, parameters)
        local isTierPortal = rewardEntry.Asset == currentPortal
        local portalDropped = resultEntry ~= nil

        if isTierPortal and isOwner then
            local portalTier = currentTier
            if portalDropped then
                portalTier = math.min(portalTier + 1, Portals.MaxTier)
            end
            table.insert(portals, { Asset = rewardEntry.Asset, Data = { Tier = portalTier } })
        elseif isTierPortal and portalDropped then
            table.insert(portals, { Asset = rewardEntry.Asset, Data = { Tier = currentTier } })
        elseif portalDropped then
            table.insert(portals, { Asset = rewardEntry.Asset })
        end
    end

    -- Generate options for all dropped portals, for player selection
    local options = {}
    for _, rewardEntry: Types.RewardEntry in portals do
        table.insert(options, self:GeneratePortalOptions(player, rewardEntry))
    end
    return options
end

-- Override GameClass.OnRewardCutscene to prompt player's portal selections. Updates
-- game's ResultData to include selected portals. OnRewardCutscene was chosen because it
-- allows yielding before player's end screen is prompted.
function Portal.OnRewardCutscene(self: Class, player: Player, isVictory: boolean, gameResultData: {})
    if not isVictory then
        return
    end
    local selection = self.AutoPortalSelection

    local pendingPortals = self.PendingPortalOptions[player]
    if not pendingPortals then
        pendingPortals = {}
        self.PendingPortalOptions[player] = pendingPortals
    end

    local portalsToGive = self:GetRewardPortals(player)
    TableUtils.MutExtend(pendingPortals, portalsToGive)

    local gamePlayer = self:GetGamePlayer(player)
    local playerClass = gamePlayer.PlayerClass

    for _, options in portalsToGive do
        local portalData, portalId = self:PromptPortalSelection(player, options)
        if portalData then
            table.insert(gameResultData.Rewards, portalData)
            if selection and selection.Owner == player and portalData.Asset == selection.Asset then
                selection.SelectedPortalID = portalId
            end
        end

        local index = table.find(pendingPortals, options)
        if index then
            table.remove(pendingPortals, index)
        end
    end

    -- Update game's ResultData to include selected portals.
    local currentResultData = playerClass:SessionGet({ "GameResults" })
    if currentResultData == gameResultData then
        playerClass:SessionSet({ "GameResults" }, gameResultData)
    end
    if selection then
        selection.PendingPlayers[player] = nil
        task.defer(function()
            if next(self) then
                self:TryAutoPortalSelection(selection)
            end
        end)
    end
end

function Portal.HasNextStage(self: Class)
    return false
end

function Portal.IsRestartDisabled(self: Class)
    local portalData = self:GetPortalData()
    if not portalData then
        return true
    end

    local parameters: Parameters = self:GetParameters()
    local ownerUserId = parameters.PortalOwnerUserId
    local owner = Players:GetPlayerByUserId(ownerUserId)

    if not self:HasPlayer(owner) then
        return true
    end

    local losses = portalData.Losses or 0
    if losses >= Portals.Lives then
        return true
    end
    return false
end

-- Extend GameClass.Restart to force portal selection if portal no longer exists or if
-- portal lives are depleted
function Portal.Restart(self: Class)
    local isPortalSelectionRequired = false

    local portalData = self:GetPortalData()
    if not portalData then
        isPortalSelectionRequired = true
    end
    local losses = portalData and portalData.Losses or 0
    if losses >= Portals.Lives then
        isPortalSelectionRequired = true
    end

    if isPortalSelectionRequired then
        local host = self:GetAnyHost()
        Nodes.CLIENT_WARN:FireClient(host, `Select a new portal to restart!`)

        if self:IsActive() then
            self:End(false)
        end
        self.StopGameActions = nil
    else
        return GameClass.Restart(self)
    end
end

function Portal.Next(self: Class) end
function Portal.SetNextParameters(self: Class) end

function Portal.Request_SelectPortal(self: Class, player: Player, portalId: unknown)
    local host = self:GetAnyHost()
    if host and host ~= player then
        return
    end
    if self:IsActive() then
        return
    end
    if not self:VerifyAllPlayersCanPlay() then
        return
    end
    if self.StopGameActions then
        return
    end

    self:SetPortalID(player, portalId)
end

return Portal
