local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PartyClass = require(ServerStorage.Modules.PartyClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PortalClass = require(script.PortalClass)
local Portals = require(ReplicatedStorage.Shared.Information.Portals)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Utils = require(ReplicatedStorage.Shared.Utils)
local roundNumber = require(ReplicatedStorage.FusionPackage.Utils.roundNumber)
local gameModifiers = TableUtils.Keys(Information.GameModifiers.List)
local elements = TableUtils.Keys(Information.Elements.ElementData)
local archetypes = TableUtils.Keys(Information.Archetypes.ArchetypeData)

local function createPortalData(portalName: string, overrideData: {}?)
    local portalInfo: Portals.PortalInfo? = Information:GetAsset(portalName)
    if not portalInfo then
        warn(`attempted to create unknown portal {portalName}`)
        return
    end

    local random = Random.new()
    local portalData = {
        Asset = portalName,
        Tier = Portals:GetPortalBaseTier(portalName),
        Losses = 0,
        Augment = 0,

        MapIndex = random:NextInteger(1, #portalInfo.PossibleMaps),
        Modifiers = {},
        Elements = {},
        Archetypes = {},

        ElementValues = {},
        ArchetypeValues = {},

        ObtainedAt = os.time()
    }

    -- Generate modifiers, resistances
    local toGenerate = {
        {
            portalData.Modifiers,
            portalInfo.ModifierCount,
            portalInfo.PossibleModifiers,
            portalInfo.ForcedModifiers,
            gameModifiers
        },
        {
            portalData.Elements,
            portalInfo.ElementCount,
            portalInfo.PossibleElements,
            portalInfo.ForcedElements,
            elements
        },
        {
            portalData.Archetypes,
            portalInfo.ArchetypeCount,
            portalInfo.PossibleArchetypes,
            portalInfo.ForcedArchetypes,
            archetypes
        }
    }
    for _, pools in toGenerate do
        local output, count = pools[1], pools[2]
        local possiblePool, forcedPool = pools[3], pools[4]
        local fallbackPool = pools[5]

        -- If no possible pool defined, all are possible
        if #possiblePool == 0 then
            possiblePool = fallbackPool
        end

        -- Create shuffled pool of non-forced values
        local randomPool = table.clone(possiblePool)
        random:Shuffle(randomPool)

        for _, forcedValue in forcedPool do
            local index = table.find(randomPool, forcedValue)
            if index then
                table.remove(randomPool, index)
            end
        end

        -- Save shuffled value indexes
        for index = 1, count do
            output[index] = table.find(possiblePool, randomPool[index])
        end
    end

    -- Generate resistance values
    for index = 1, portalInfo.ElementCount do
        portalData.ElementValues[index] = roundNumber(random:NextNumber(), 2)
    end
    for index = 1, portalInfo.ArchetypeCount do
        portalData.ArchetypeValues[index] = roundNumber(random:NextNumber(), 2)
    end

    -- If passed override data, merge into base data
    if overrideData then
        portalData = TableUtils.Merge(portalData, overrideData)
    end
    return portalData
end

local function tryAugmentPortal(
    playerClass: PlayerClasses.Class,
    portalData: Portals.PortalData?,
    targetUpgrade: number?
): (boolean?, string?)
    if not portalData then
        return
    end

    local currentUpgrade = portalData.Augment or 0
    local targetUpgrade = targetUpgrade or math.min(Portals.MaxAugments, currentUpgrade + 1)
    if currentUpgrade == targetUpgrade then
        return
    end
    if not Utils:VerifyNumber(targetUpgrade, 0, Portals.MaxAugments, true) then
        return
    end

    local source = { SourceType = "Augment" }
    local requiredAssets = Portals:GetAugmentCost(portalData, targetUpgrade)
    if not playerClass:TryRemoveRequirements(requiredAssets, nil, source) then
        return false, "You don't have enough resources to augment this portal!"
    end

    local highestUpgrade = portalData.MaxAugment or 0
    portalData.Augment = targetUpgrade
    portalData.MaxAugment = math.max(highestUpgrade, targetUpgrade)
    return true
end

local function shouldAutoAugmentPortal(
    playerClass: PlayerClasses.Class,
    portalData: Portals.PortalData,
    portalSettings: Portals.PortalSettings
)
    if not portalSettings.AutoAugmentEnabled then
        return false
    end

    local minTier = portalSettings.AutoAugmentMinTier or 1
    local maxTier = portalSettings.AutoAugmentMaxTier or Information.Portals.MaxTier
    local tier = portalData.Tier
    if tier < minTier or tier > maxTier then
        return false
    end

    local minGold = portalSettings.AutoAugmentMinGold or 0
    local ownedGold = playerClass:GetAssetAmount("Gold")
    if ownedGold < minGold then
        return false
    end
    return true
end

local function addPortalData(player: Player, portalData: Portals.PortalData)
    local playerClass = PlayerClasses[player]
    local portalName = portalData.Asset
    local portalId = Information:GenerateAssetId(portalName)

    local portalSettings: Portals.PortalSettings = playerClass:Get({ "Settings", "PortalSettings", portalName }) or {}
    if shouldAutoAugmentPortal(playerClass, portalData, portalSettings) then
        local success = tryAugmentPortal(playerClass, portalData, portalSettings.AutoAugmentTarget)
        if success then
            local displayName = Information:GetAssetDisplayName(portalName)
            playerClass:SendSuccess(`{displayName} auto-augmented to augment {portalSettings.AutoAugmentTarget}!`)
        end
    end

    playerClass:Set({ "PortalData", portalId }, portalData)
    playerClass:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = portalName,
        AssetType = "Portal",
        Tier = portalData.Tier
    })
    return portalId, portalData
end

local function addPortal(player: Player, portalName: string, overrideData: {}?)
    local portalData = createPortalData(portalName, overrideData)
    return addPortalData(player, portalData)
end

local function removePortal(player: Player, portalId: string)
    local playerClass = PlayerClasses[player]
    playerClass:Set({ "PortalData", portalId }, nil)
end

local function requestAugmentPortal(player: Player, portalId: string, targetUpgrade: number?): boolean?
    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("AugmentPortal", 0.5) then
        return
    end

    local portalData = playerClass:Get({ "PortalData", portalId })
    if not portalData then
        return
    end

    -- Check if portal is currently being used - prevents player from augmenting at the
    -- end of the game and claiming augmented reward
    if playerClass:IsInActiveGame() then
        local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
        local parameters = currentGame and currentGame:GetParameters() or {}
        local activePortalId = parameters.PortalID

        if activePortalId == portalId then
            playerClass:SendWarning("You can't augment an active portal!")
            return
        end
    end

    local success, reason = tryAugmentPortal(playerClass, portalData, targetUpgrade)
    if success then
        playerClass:Set({ "PortalData", portalId }, portalData)
        Nodes.PORTAL_CHANGED:FireSelf(portalId, player)
    elseif reason then
        playerClass:SendWarning(reason)
    end
    return success
end

local function activatePortal(player: Player, portalId: string)
    if typeof(portalId) ~= "string" then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if playerClass:IsInAFKChamber() then
        playerClass:SendWarning("You cannot activate a portal from the AFK chamber!")
        return
    end

    if playerClass:IsInActiveGame() then
        playerClass:SendWarning("You cannot activate a portal during an active game!")
        return
    end

    local portalData: Portals.PortalData? = playerClass:Get({ "PortalData", portalId })
    if typeof(portalData) ~= "table" then
        playerClass:SendWarning("Portal not found!")
        return
    end

    local queueData = Portals:GetQueueData(portalId, portalData, player.UserId)
    if not queueData then
        playerClass:SendWarning("Portal data is invalid!")
        return
    end

    if playerClass:IsInGame() then
        local currentGame = playerClass:GetCurrentGame()
        local parameters = currentGame:GetParameters()

        if parameters.Gamemode == "Portal" then
            currentGame:Request_SelectPortal(player, portalId)
        else
            local party = PartyClass.GetParty(player)
            if not party then
                return
            end

            local success = party:Request_SetQueueData(player, queueData)
            if success then
                party:Request_StartGame(player)
            end
        end
        return
    else
        if PartyClass.GetParty(player) then
            playerClass:SendWarning("Already in a party!")
            return
        end
    end

    local losses = portalData.Losses or 0
    if losses >= 3 then
        removePortal(player, portalId)
        playerClass:SendWarning("This portal has no attempts left!")
        return
    end

    local portalClass = PortalClass.new({
        Leader = player,
        PortalName = portalData.Asset,
        QueueData = queueData
    })
    portalClass:Replicate()
    playerClass:SendSuccess("Portal activated!")
end

--[[
    8/31/26
    - Changed MapCompletionData ActName from number to string, due to data loss
]]
local function repairCompletionData(player: Player, playerClass: PlayerClasses.Class)
    if playerClass:Get({ "DataRepairs", "PortalPity" }) == 1 then
        return
    end

    playerClass:Set({ "DataRepairs", "PortalPity" }, 1)

    local portalCompletionData = playerClass:Get({ "CompletedMaps", "Portal" })
    if not portalCompletionData then
        return
    end

    local hasChanged = false

    for portalName, portalTiers in portalCompletionData do
        for portalTier: number | string, tierData in portalTiers do
            if type(portalTier) == "string" then
                continue
            end

            portalTiers[portalTier] = nil
            portalTiers[tostring(portalTier)] = tierData
            hasChanged = true
        end
    end
    if hasChanged then
        playerClass:Set({ "CompletedMaps", "Portal" }, portalCompletionData)
    end
end
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(repairCompletionData)

-- Server
Nodes.PORTAL_CREATE:IgnoreClient()
Nodes.PORTAL_CREATE:Connect(createPortalData)

Nodes.PORTAL_ADD:IgnoreClient()
Nodes.PORTAL_ADD:Connect(addPortal)

Nodes.PORTAL_ADD_DATA:IgnoreClient()
Nodes.PORTAL_ADD_DATA:Connect(addPortalData)

Nodes.PORTAL_REMOVE:IgnoreClient()
Nodes.PORTAL_REMOVE:Connect(removePortal)

Nodes.PORTAL_CHANGED:IgnoreClient()

-- Server & Client
Nodes.PORTAL_ACTIVATE:Connect(activatePortal)
Nodes.PORTAL_AUGMENT:Connect(requestAugmentPortal)
