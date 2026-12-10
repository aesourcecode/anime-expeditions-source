local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)

local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)
local Information = require(ReplicatedStorage.Shared.Information)
local ItemUtils = require(ReplicatedStorage.Shared.ItemUtils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local PassivesDirectory = script.Passives

const WATER_TAG = "Water"
const DEFAULT_THROW_DURATION = 0.75
const DEFAULT_REEL_DURATION = 1
const DEFAULT_PARAMETERS = Information.FishingRodInfo.DEFAULT_PARAMETERS

const FishingState: Types.FishingState = {
    EquippedRodId = nil,
    Stage = "Idle",
    TimeCasted = nil,
    Parameters = DEFAULT_PARAMETERS,
    Modifiers = {}
}

const random = Random.new()

local function isPlayerFishing(player: Player): boolean
    local playerClass = PlayerClasses[player]
    -- A leaving player's class may already be destroyed, which empties it.
    if not playerClass or not next(playerClass) then
        return false
    end
    return playerClass:SessionGet({ "FishingState", "Stage" }) ~= "Idle"
end

local function hasModifier(player: Player, modifier: string): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass or not next(playerClass) then
        return false
    end
    return playerClass:SessionGet({ "FishingState", "Modifiers", modifier }) ~= nil
end

local function isCastCurrent(playerClass, timeCasted): boolean
    return playerClass and next(playerClass) and playerClass:SessionGet({ "FishingState", "TimeCasted" }) == timeCasted
end

local function delayCast(playerClass, timeCasted: number?, delay: number, callback: () -> ())
    task.delay(delay, function()
        if not isCastCurrent(playerClass, timeCasted) then
            return
        end
        callback()
    end)
end

local function cleanupPlayerFishing(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not isPlayerFishing(player) then
        return
    end
    playerClass.Maid.AwaitFishingResult = nil
    playerClass:SessionSet({ "FishingState", "TimeCasted" }, nil)
    playerClass:SessionSet({ "FishingState", "Stage" }, "Idle")
    Nodes.FISHING_VISUAL_STAGE_CHANGED:FireAllClients(player, "Idle")
end

local function setupPlayerRod(player: Player, rodInfo: Types.AssetInfo)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local passives = rodInfo.Passives or {}

    local rodPassiveMaid = Maid.new()
    playerClass.Maid.RodPassives = rodPassiveMaid

    for _, passiveName in passives do
        local passiveModule = PassivesDirectory:FindFirstChild(passiveName, true)
        if not passiveModule then
            warn(`Rod passive module not found for {passiveName}`)
            continue
        end

        local success, result = pcall(require, passiveModule)
        if not success then
            warn(result)
            continue
        end

        local passiveFunction = result
        local passiveMaid = Maid.new()
        rodPassiveMaid[passiveName] = passiveMaid

        local success2, err = pcall(passiveFunction, player, passiveMaid)
        if not success2 then
            warn(err)
        end
    end
end

local function tryGiveLuckyRod(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if playerClass:HasFishingRod("LuckyRod") then
        return
    end

    local rng = random:NextNumber() <= 0.01
    if not rng then
        return
    end

    playerClass:AddFishingRod("LuckyRod")
    playerClass:PromptObtainedRewardSlots({ { Asset = "LuckyRod", Amount = 1 } })
end

Nodes.PLAYER_CLASS_LOADED:Connect(function(player, playerClass)
    playerClass:SessionReconcileSet({ "FishingState" }, table.clone(FishingState))

    if not playerClass:HasFishingRod("NormalRod") then
        local fishingRodId = playerClass:AddFishingRod("NormalRod")
        if fishingRodId then
            playerClass:EquipFishingRod(fishingRodId)
        end
    end
    if not playerClass:HasTitle("FishingRank1Title") then
        playerClass:AddTitle("FishingRank1Title")
    end

    playerClass.Maid.FishingRodEquipped = playerClass.FishingRodEquipped:Connect(function(fishingRodId: string)
        local activeRodId = playerClass:SessionGet({ "FishingState", "EquippedRodId" })
        if not activeRodId or activeRodId == fishingRodId then
            return
        end

        local rodModel = Nodes.ASSET_EQUIP_MODEL:InvokeSelf(player, "FishingRod", fishingRodId)
        if not rodModel then
            return
        end

        cleanupPlayerFishing(player)

        playerClass:SessionSet({ "FishingState", "EquippedRodId" }, fishingRodId)
        local rodData = playerClass:GetFishingRodData(fishingRodId)
        setupPlayerRod(player, Information:GetAsset(rodData.Asset))
    end)

    playerClass.Maid.FishingRodUnequipped = playerClass.FishingRodUnequipped:Connect(function(fishingRodId: string)
        local activeRodId = playerClass:SessionGet({ "FishingState", "EquippedRodId" })
        if activeRodId ~= fishingRodId then
            return
        end

        cleanupPlayerFishing(player)

        Nodes.ASSET_UNEQUIP_MODEL:InvokeSelf(player)
        playerClass.Maid.RodPassives = nil
        playerClass:SessionSet({ "FishingState", "EquippedRodId" }, nil)
    end)

    local function onCharacterAdded(character)
        cleanupPlayerFishing(player)
    end
    player.CharacterAdded:Connect(onCharacterAdded)
    if player.Character then
        task.spawn(function()
            onCharacterAdded(player.Character)
        end)
    end
end)
Players.PlayerRemoving:Connect(cleanupPlayerFishing)

local function isFishingAllowedInCurrentGame(player: Player): (boolean, string?)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if currentGame and currentGame.CanPlayerFish then
        return currentGame:CanPlayerFish(player)
    end
    return true
end

local function canPlayerFish(player: Player, targetLocation: Vector3): (boolean, string?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    local isPlayerFishing = isPlayerFishing(player)
    if isPlayerFishing then
        return false, `You are already fishing!`
    end

    if not ItemUtils:IsPlayerNearWater(player, 75) then
        return false, `You are too far away!`
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or (root.Position - targetLocation).Magnitude > 75 then
        return false, `You can't fish from that far away!`
    end

    return isFishingAllowedInCurrentGame(player)
end

local function getLureTime(lureSpeed: { number }): number
    local min, max = lureSpeed[1], lureSpeed[2]
    if not max then
        return min
    end
    return random:NextNumber(min, max)
end

local MapLootPool = {}
local function buildDefaultLootPool()
    Information:WaitForSync()
    for itemId, itemInfo in Information.Items do
        if itemInfo.SubType ~= "Fish" then
            continue
        end
        if not itemInfo.Maps then
            continue
        end

        local rarity = itemInfo.Rarity or "Rare"

        for _, mapName in itemInfo.Maps do
            MapLootPool[mapName] = MapLootPool[mapName] or {}
            MapLootPool[mapName][rarity] = MapLootPool[mapName][rarity] or {}

            table.insert(MapLootPool[mapName][rarity], itemId)
        end
    end
end
task.defer(buildDefaultLootPool)

local function getDefaultLootPool(
    player: Player,
    rodInfo: Types.AssetInfo,
    rarity: string,
    mapName: string
): { { string | Types.RewardEntry } }
    local lobbyPool = MapLootPool["Lobby"] and MapLootPool["Lobby"][rarity] or {}
    if mapName == "Lobby" then
        return lobbyPool
    end

    local mapPool = MapLootPool[mapName] and MapLootPool[mapName][rarity] or {}
    local combinedPool = TableUtils.Extend(lobbyPool, mapPool)
    return combinedPool
    -- return Information.FishingRodInfo.FishLootPool[rarity] or {}
end

local function getRarityPull(rodInfo: Types.AssetInfo)
    local rarityPlan = LootPlan.newSingle()
    for key, value in rodInfo do
        local rarity = string.match(key, "^BiteLuck(%a+)$") -- ["Bite Luck (Legendary)"] = "BiteLuckLegendary",
        if not rarity or type(value) ~= "number" then
            continue
        end
        rarityPlan:AddLoot(rarity, value)
    end
    return rarityPlan:GetRandomLoot()
end

local function getQualityFromRandom(rand: number): number
    local STEEPNESS = 3.5
    return (math.exp(rand * STEEPNESS) - 1) / (math.exp(STEEPNESS) - 1)
end

local function getCatchReward(player: Player, rodInfo: Types.AssetInfo): (Types.RewardEntry, Types.Rarity)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        warn("no playercass")
        return
    end

    local lootPool: { { string | Types.RewardEntry } }
    local forcedRarity = Nodes.FISHING_LOOTPOOL_RARITY_GET:InvokeSelfForPlayer(player, rodInfo)
    local rarity = forcedRarity or getRarityPull(rodInfo)

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)

    -- Reroll Rarity if needed
    if not forcedRarity and currentGame and currentGame.GetFishingRarity then
        rarity = currentGame:GetFishingRarity(player, rodInfo, rarity) or rarity
    end

    -- Get Loot Pool
    local mapName = "Lobby"
    if currentGame and currentGame.GetFishingLootPool then
        lootPool = currentGame:GetFishingLootPool(player, rodInfo, rarity)
    elseif currentGame and currentGame.GetParameters then
        local params = currentGame:GetParameters()
        mapName = params.MapName or mapName
    end
    if not lootPool then
        lootPool = getDefaultLootPool(player, rodInfo, rarity, mapName)
    end

    local modifiedLootPool = Nodes.FISHING_LOOTPOOL_GET:TryInvokeSelf(lootPool) or lootPool
    local plan = LootPlan.newSingle()
    for index, asset in modifiedLootPool do
        local chance = typeof(asset) == "table" and asset.Chance or 1
        plan:AddLoot(index, chance)
    end

    local reward = plan:GetRandomLoot()
    if not reward then
        warn(`Reward from fishing was not found for {player.Name}: {reward}`)
        return
    end

    local rewardEntry = modifiedLootPool[reward]
    rewardEntry = typeof(rewardEntry) == "string" and { Asset = rewardEntry, Amount = 1 } or table.clone(rewardEntry)

    local rewardInfo = Information:GetAsset(rewardEntry.Asset)
    if rewardInfo and rewardInfo.SubType == "Fish" then
        local quality = getQualityFromRandom(random:NextNumber())
        local length = getQualityFromRandom(random:NextNumber())
        rewardEntry.Data = {
            Quality = math.ceil(quality * 100) / 100,
            Length = math.ceil(length * 100) / 100
        }
    end

    local modifiedRewardEntry = Nodes.FISHING_REWARD_GET:TryInvokeSelf(player, rodInfo, rewardEntry) or rewardEntry
    return modifiedRewardEntry, rarity
end

local function incrementFishingObjectives(player, rewardEntry, assetInfo, grantedRewardsInfo)
    local grantedRewardInfo = grantedRewardsInfo or {}
    local rewardInfo = grantedRewardInfo[1] or {}

    local info = {
        Asset = rewardEntry.Asset,
        AssetType = assetInfo.Type,
        SubType = assetInfo.SubType,
        Rarity = rewardInfo.Rarity or assetInfo.Rarity,
        Amount = rewardEntry.Amount,
        Trait = rewardInfo.Trait or rewardEntry.Trait
    }
    Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(player, "CatchFish", 1, info)
end

local function grantCatch(
    player: Player,
    rodInfo: Types.AssetInfo,
    fishingRodData: Types.AssetData,
    rewardEntry: Types.RewardEntry,
    extraData: {}?
)
    extraData = extraData or {}

    local addedIds, addedEntries, rewardEntries = {}, {}, {}
    local assetInfo = Information:GetAsset(rewardEntry.Asset)
    local rarity = assetInfo and assetInfo.Rarity or "Rare"
    local milestoneEXP = Information.FishingRodInfo.MilestoneExpPerRarity[rarity]
    Nodes.ADD_BATTLEPASS_EXP:InvokeSelf(player, "SummerFishingEvent", milestoneEXP)

    local playerClass = PlayerClasses[player]
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)

    local hasGranted = false
    local grantedRewardsInfo = nil
    if currentGame and currentGame:IsActive() and currentGame.GrantFishingReward then
        hasGranted, grantedRewardsInfo = currentGame:GrantFishingReward(player, rodInfo, rewardEntry)
    elseif assetInfo.SubType ~= "Fish" then
        return
    end

    local fishingEvent = Nodes.EVENT_GET:InvokeSelf("SummerFishingEvent")
    if not extraData.NoRecord and fishingEvent and fishingEvent:GetActive() then
        local fishingRankEXP = assetInfo.EXP or Information.FishingRodInfo.FishingRanks:GetRarityExperience(rarity)

        if typeof(fishingRankEXP) == "table" then
            local min, max = fishingRankEXP[1], fishingRankEXP[2]
            fishingRankEXP = math.random(min, max or min)
        end

        fishingEvent:AddFishingExp(player, fishingRankEXP)

        if assetInfo.SubType == "Fish" then
            playerClass:IncrementStat("FishCaught", 1, true)
            playerClass:TryGiveRecyclingRod()
        end
    end

    if not extraData.NoRecord and currentGame and currentGame.RecordFishCaught then
        currentGame:RecordFishCaught()
    end

    Nodes.FISHING_REWARD_RECEIVED:TryInvokeSelf(player, rewardEntry)

    if assetInfo.SubType == "Fish" then
        local quality, length = rewardEntry.Data.Quality, rewardEntry.Data.Length
        Nodes.INDEX_ADD:InvokeSelf(player, "Fish", rewardEntry.Asset, {
            Quality = quality,
            Length = length
        })
        -- Instead of granting this fish, grant summer currency instead. Remove this if we
        -- decide to do an inventory to manually sell.
        if not hasGranted then
            local rewards = Information.FishingRodInfo:GetSellRewards(rewardEntry.Data, assetInfo)
            if fishingEvent and fishingEvent:GetActive() then
                for _, sellReward in rewards do
                    if sellReward.Asset == "SummerCurrency" then
                        sellReward.Amount = fishingEvent:GetBoostedAmount(player, sellReward.Amount)
                        -- sellReward.Amount +=
                        -- fishingEvent:GrantAdditionalCurrency(player)
                    end
                end
            end

            playerClass:TryRewardEntries(rewards, nil, true, false, { SourceType = "Fishing" })
            hasGranted = true
        end
    end

    local promptReward = TableUtils.Merge(rewardEntry, {
        Quality = rewardEntry.Data and rewardEntry.Data.Quality or rewardEntry.Quality,
        Length = rewardEntry.Data and rewardEntry.Data.Length or rewardEntry.Length
    })
    if rewardEntry.Asset == "ExpeditionTome" or rewardEntry.Asset == "EquipmentTome" then
        local tomeNames = {}
        for _, grantedReward in grantedRewardsInfo or {} do
            if grantedReward.Asset ~= rewardEntry.Asset then
                continue
            end
            if grantedReward.Trait then
                local traitInfo = Information.Traits:GetTraitInfo(grantedReward.Trait) or {}
                table.insert(tomeNames, `{traitInfo.DisplayName or grantedReward.Trait} Tome`)
            elseif grantedReward.Equipment and grantedReward.Equipment.Asset then
                local equipmentName = Information:GetAssetDisplayName(grantedReward.Equipment.Asset)
                table.insert(tomeNames, `{equipmentName} Tome`)
            end
        end
        if #tomeNames > 0 then
            promptReward.CatchDisplayName = table.concat(tomeNames, ", ")
        end
    end
    Nodes.FISHING_PROMPT_OBTAINED:FireClient(player, promptReward)

    incrementFishingObjectives(player, rewardEntry, assetInfo, grantedRewardsInfo)
    tryGiveLuckyRod(player)

    if hasGranted then
        return true
    end
    return playerClass:TryRewardEntry(rewardEntry, nil, { SourceType = "Fishing" })
end

local function getFishingParameters(player: Player, rewardEntry: Types.RewardEntry): Types.FishingParameters
    local assetInfo = Information:GetAsset(rewardEntry.Asset)
    assert(assetInfo.Type, `Asset {rewardEntry.Asset} does not have an asset type.`)
    local assetType = assetInfo.Type

    local parameters = {
        Length = assetInfo.Length or DEFAULT_PARAMETERS.Length,
        Acceleration = assetInfo.Acceleration or DEFAULT_PARAMETERS.Acceleration,
        Speed = assetInfo.Speed or DEFAULT_PARAMETERS.Speed,
        MovementFrequency = assetInfo.MovementFrequency or DEFAULT_PARAMETERS.MovementFrequency,
        Tracking = assetInfo.Tracking or DEFAULT_PARAMETERS.Tracking
    }

    if hasModifier(player, "Inked") then
        parameters.Acceleration += math.random(1, 3) / 10

        local movementBonus = math.random(1, 3) / 10
        parameters.MovementFrequency[1] = parameters.MovementFrequency[1] + movementBonus
        parameters.MovementFrequency[2] = (parameters.MovementFrequency[2] or parameters.MovementFrequency[1])
            + movementBonus
    end

    Nodes.FISHING_GET_PARAMETERS:FireSelf(player, rewardEntry, parameters) -- table will mutate as long as fireself isn't deferred

    return parameters
end

local function tryCastingReel(player: Player, targetLocation: Vector3): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    if not playerClass:Debounce("CastReel", 1) then
        playerClass:SendWarning(`You can't do that right now, try again!`)
        return false
    end

    if not targetLocation then
        cleanupPlayerFishing(player)
        return
    end

    local fishingRodId, fishingRodData = playerClass:GetEquippedFishingRod()
    if not fishingRodId then
        playerClass:SendWarning(`Please equip a fishing rod first!`)
        return false
    end

    local success, reason = canPlayerFish(player, targetLocation)
    if not success then
        playerClass:SendWarning(reason or `You can't do that right now, try again!`)
        return false
    end

    -- Make sure the fishing rod is equipped
    Nodes.ASSET_EQUIP_MODEL:InvokeSelf(player, "FishingRod", fishingRodId)

    local rodInfo = Information:GetAsset(fishingRodData.Asset) or {}
    local lureTime = getLureTime(rodInfo.LureSpeed or { 5 })
    local throwDuration = rodInfo.ThrowDuration or DEFAULT_THROW_DURATION
    local reelDuration = rodInfo.ReelDuration or DEFAULT_REEL_DURATION

    local rewardEntry, rarity = getCatchReward(player, rodInfo)
    if not rewardEntry or not rewardEntry.Asset then
        return false
    end

    local parameters = getFishingParameters(player, rewardEntry)

    playerClass:SessionSet({ "FishingState", "EquippedRodId" }, playerClass:SessionGet({ "EquippedAssetId" }))
    playerClass:SessionSet({ "FishingState", "Parameters" }, parameters)
    playerClass:SessionSet({ "FishingState", "Stage" }, "Waiting")
    Nodes.FISHING_VISUAL_STAGE_CHANGED:FireAllClients(player, "Waiting", targetLocation, fishingRodId, rodInfo.Asset)

    local timeCasted = os.time()
    playerClass:SessionSet({ "FishingState", "TimeCasted" }, timeCasted)

    delayCast(playerClass, timeCasted, throwDuration, function()
        delayCast(playerClass, timeCasted, lureTime, function()
            playerClass:SessionSet({ "FishingState", "Stage" }, "Reeling")
            Nodes.FISHING_VISUAL_STAGE_CHANGED:FireAllClients(player, "Reeling")

            local startMinigameTime = os.clock()
            playerClass.Maid.AwaitFishingResult = Nodes.FISHING_RESULT:Connect(function(
                resultPlayer: Player,
                success: boolean,
                extraData: {}?
            )
                if resultPlayer ~= player or not isCastCurrent(playerClass, timeCasted) then
                    return
                end

                -- Stops from firing success instantly, unless SkipMinigame is true Can
                -- kinda allow auto-rod to be slightly better than exploiters maybe
                if not parameters.SkipMinigame and os.clock() - startMinigameTime < 0.5 then
                    return
                end

                playerClass.Maid.AwaitFishingResult = nil

                if success then
                    grantCatch(player, rodInfo, fishingRodData, rewardEntry)
                end

                Nodes.FISHING_RESULT_SET:FireSelf(
                    player,
                    success,
                    rewardEntry,
                    fishingRodData,
                    rodInfo,
                    extraData or {}
                )

                playerClass:SessionSet({ "FishingState", "Stage" }, success and "Success" or "Fail")
                Nodes.FISHING_VISUAL_STAGE_CHANGED:FireAllClients(player, success and "Success" or "Fail")
                delayCast(playerClass, timeCasted, 0.5, function()
                    playerClass:SessionSet({ "FishingState", "TimeCasted" }, nil)
                    playerClass:SessionSet({ "FishingState", "Stage" }, "Idle")
                    Nodes.FISHING_VISUAL_STAGE_CHANGED:FireAllClients(player, "Idle")
                end)
            end)
        end)
    end)

    return true
end

local function tryCancelReel(player: Player, force: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not force and not playerClass:Debounce("CancelReel", 0.2) then
        return
    end

    cleanupPlayerFishing(player)
end

local function equipFishingRod(player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    local allowed, reason = isFishingAllowedInCurrentGame(player)
    if not allowed then
        if reason then
            playerClass:SendWarning(reason)
        end
        return false
    end

    local fishingRodId, fishingRodData = playerClass:GetEquippedFishingRod()
    if not fishingRodId then
        playerClass:SendWarning(`You need to equip a fishing rod in the Fishing Menu!`)
        return false
    end

    local activeRodId = playerClass:SessionGet({ "FishingState", "EquippedRodId" })
    if activeRodId == fishingRodId then
        local character = player.Character
        if character and character:FindFirstChild(fishingRodId) then
            return true
        end
    end

    if not playerClass:Debounce("EquipRod", 1) then
        return false
    end

    local rodModel = Nodes.ASSET_EQUIP_MODEL:InvokeSelf(player, "FishingRod", fishingRodId)
    if not rodModel then
        return false
    end

    Nodes.TRY_PROMPT_TUTORIAL:FireSelf(player, Information.Tutorials.GeneralFishing)

    setupPlayerRod(player, Information:GetAsset(fishingRodData.Asset))
    playerClass:SessionSet({ "FishingState", "EquippedRodId" }, fishingRodId)
    return true
end

local function clearEquippedFishingRod(player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    if not playerClass:SessionGet({ "FishingState", "EquippedRodId" }) then
        return true
    end

    cleanupPlayerFishing(player)
    Nodes.ASSET_UNEQUIP_MODEL:InvokeSelf(player)
    playerClass.Maid.RodPassives = nil
    playerClass:SessionSet({ "FishingState", "EquippedRodId" }, nil)
    return true
end

local function unequipFishingRod(player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    if not playerClass:Debounce("EquipRod", 1) then
        return false
    end
    return clearEquippedFishingRod(player)
end

Nodes.GAME_PLAYER_ADDED:Connect(function(player: Player)
    if isFishingAllowedInCurrentGame(player) then
        return
    end

    cleanupPlayerFishing(player)
    clearEquippedFishingRod(player)
end)

local function equipFishingRodId(player: Player, fishingRodId: string)
    local playerClass = PlayerClasses[player]
    playerClass:EquipFishingRod(fishingRodId)
end

local function unequipFishingRodId(player: Player, fishingRodId: string)
    local playerClass = PlayerClasses[player]
    playerClass:UnequipFishingRod(fishingRodId)
end

local function applyFishingModifier(player: Player, modifier: string, value)
    local playerClass = PlayerClasses[player]
    playerClass:SessionSet({ "FishingState", "Modifiers", modifier }, value)
end

Nodes.IS_PLAYER_FISHING:IgnoreClient()
Nodes.IS_PLAYER_FISHING:Connect(isPlayerFishing)

Nodes.APPLY_FISHING_MODIFIER:IgnoreClient()
Nodes.APPLY_FISHING_MODIFIER:Connect(applyFishingModifier)

Nodes.GRANT_FISHING_REWARD:IgnoreClient()
Nodes.GRANT_FISHING_REWARD:Connect(grantCatch)

Nodes.GET_FISHING_REWARD:IgnoreClient()
Nodes.GET_FISHING_REWARD:Connect(getCatchReward)

Nodes.GET_FISH_QUALITY:IgnoreClient()
Nodes.GET_FISH_QUALITY:Connect(getQualityFromRandom)

-- All Server-sided passive-related nodes
Nodes.FISHING_REWARD_GET:IgnoreClient()
Nodes.FISHING_REWARD_RECEIVED:IgnoreClient()
Nodes.FISHING_RESULT_SET:IgnoreClient()
Nodes.FISHING_LOOTPOOL_GET:IgnoreClient()
Nodes.FISHING_LOOTPOOL_RARITY_GET:IgnoreClient()
Nodes.FISHING_GET_PARAMETERS:IgnoreClient()
Nodes.FISHING_GET_VARIANT_CHANCE:IgnoreClient()
Nodes.FISHING_VISUAL_STAGE_CHANGED:IgnoreClient()

Nodes.FISH_CAST_REEL:Connect(tryCastingReel)
Nodes.FISH_CANCEL_REEL:Connect(tryCancelReel)
Nodes.PLAYER_TELEPORTED_TO_AREA:Connect(function(player: Player)
    tryCancelReel(player, true)
end)
Nodes.FISH_EQUIP:HandleRequest(equipFishingRod)
Nodes.FISH_UNEQUIP:HandleRequest(unequipFishingRod)

Nodes.FISHING_ROD_EQUIP:Connect(equipFishingRodId)
Nodes.FISHING_ROD_UNEQUIP:Connect(unequipFishingRodId)

Nodes.BIND_GET_ASSET_MODEL:InvokeSelf(function(
    assetType: Types.PossibleAssetType,
    assetId: Types.AssetID,
    assetData: Types.AssetData
)
    local assetInfo = Information:GetAsset(assetData.Asset)
    if assetType ~= "FishingRod" then
        return
    end

    local assetFolder = AssetLoader:GetAsset(assetData.Asset, assetData)
    return assetFolder and assetFolder:FindFirstChild("Rod")
end)
