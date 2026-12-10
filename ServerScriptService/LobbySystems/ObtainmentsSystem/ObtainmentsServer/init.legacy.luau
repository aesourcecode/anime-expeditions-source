local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)
Information:WaitForSync()

-- // Sources
local StageDrops = Information.StageDrops
local Evolutions = Information.Evolutions
local Crafting = Information.Crafting
local Index = Information.IndexRewards
local Battlepass = Information.Battlepass
local EnemyDrops = Information.EnemyDrops
local CustomObtainments = require(script.CustomObtainments)
local EventObtainments = require(script.EventObtainments)

const DYNAMIC_SEARCHERS = { "Shops", "Quests", "EventQuests", "StageDrops", "Summonable", "TowerRewards" }

local Obtainments = {}
Obtainments.Searchers = {}
Obtainments.Cached = {}

local function isDynamic(searcherName: string)
    return table.find(DYNAMIC_SEARCHERS, searcherName)
end

-- // Searchers
function Obtainments.Searchers.Shops(player: Player, assetName: string): { Types.ShopObtainment? }
    local activeShops = Nodes.SHOP_GET_ALL:InvokeSelf()
    local hasFutureAccess = Information:HasFutureAccess(player)
    local result = {}

    for dataKey, shopClass in activeShops do
        local replica = shopClass.Replica
        if not ReplicaUtils:IsReplicatingTo(replica, player) then
            continue
        end

        for shopKey, shopInfo in shopClass.Shops do
            if shopInfo.Update and not hasFutureAccess and shopInfo.Update > Information.Update then
                continue
            end
            local shopItems = shopInfo.Items or {}

            for _, item in shopItems do
                if item.Name ~= assetName then
                    continue
                end

                table.insert(result, {
                    Type = "Shop",
                    Shop = dataKey,
                    ShopKey = shopKey,
                    Currency = item.Currency or shopInfo.Currency,
                    Price = item.Price
                })
            end
        end
    end

    return result
end

function Obtainments.Searchers.EventMilestones(player: Player, assetName: string): { Types.EventQuestObtainment? }
    local result = {}
    local foundEvents = {}

    local function checkReward(rewardEntry, eventName)
        if typeof(rewardEntry) ~= "table" then
            return
        end
        if rewardEntry.Asset == assetName and not foundEvents[eventName] then
            foundEvents[eventName] = true
            table.insert(result, {
                Type = "EventReward",
                Event = eventName
            })
        end
    end

    for eventName, eventInfo in Information.Events do
        if eventInfo.HideFromMenu then
            continue
        end

        local isActive = Nodes.EVENT_IS_ACTIVE:InvokeSelf(eventName)
        if not isActive then
            continue
        end

        local milestones = eventInfo.Milestones
        if not milestones then
            continue
        end

        for _, milestoneEntry in milestones do
            if typeof(milestoneEntry) ~= "table" then
                continue
            end

            if milestoneEntry.Reward then
                checkReward(milestoneEntry.Reward, eventName)
            else
                for _, rewardEntry in milestoneEntry do
                    checkReward(rewardEntry, eventName)
                end
            end
        end
    end

    return result
end

function Obtainments.Searchers.StageDrops(player: Player, assetName: string): { Types.GameDropObtainment? }
    local hasFutureAccess = Information:HasFutureAccess(player)
    local challengeTypes, result = {}, {}

    local assetType = Information:GetAssetType(assetName)
    local allowedFirstTimeAssets = { "Unit" }
    local isFirstTimeAllowed = table.find(allowedFirstTimeAssets, assetType)

    for _, entry in StageDrops.Entries do
        if entry.Asset ~= assetName then
            continue
        end
        if entry.Gamemode == "Portal" then
            continue
        end
        if entry.FirstTimeReward and not isFirstTimeAllowed then
            continue
        end
        if entry.Update and not hasFutureAccess and entry.Update > Information.Update then
            continue
        end

        local gamemode = entry.Gamemode

        -- "$Rift stages" opens the Story menu. Rift drops point at Demonic Rift in
        -- EventObtainments.
        if gamemode == "Rift" then
            continue
        end
        -- IgnoreClientQueueData modes are server-started only; a GameDrop link would open
        -- Play.
        local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode] or {}
        if gamemodeInfo.IgnoreClientQueueData then
            continue
        end

        if gamemode == "Event" then
            local eventId = entry.MapName
            if not eventId then
                continue
            end
            gamemode = eventId
        end

        if gamemode == "Challenge" and entry.ChallengeType then
            if not table.find(challengeTypes, entry.ChallengeType) then
                table.insert(challengeTypes, entry.ChallengeType)
            end
        elseif gamemode == "Tournament" and entry.MapName then
            table.insert(result, {
                Type = "Tournament",
                TournamentType = entry.MapName
            })
        elseif Information.Events[gamemode] then
            local eventName = gamemode
            local isActive = Nodes.EVENT_IS_ACTIVE:InvokeSelf(eventName)
            if not isActive then
                continue
            end

            table.insert(result, {
                Type = "EventReward",
                Event = eventName
            })
        else
            table.insert(result, {
                Type = "GameDrop",

                Amount = entry.Amount,
                Chance = entry.Chance,
                Pity = entry.Pity,

                Gamemode = gamemode,
                ActName = entry.ActName,
                MapName = entry.MapName,
                Difficulty = entry.Difficulty,
                ChallengeType = entry.ChallengeType,
                Host = entry.Host
            })
        end
    end

    if #challengeTypes > 0 then
        table.insert(result, 1, {
            Type = "ChallengeTypes",
            ChallengeTypes = challengeTypes
        })
    end
    return result
end

-- Tower first-clear currency and milestone sources are not ordinary repeatable drops.
function Obtainments.Searchers.TowerRewards(player: Player, assetName: string): { { any } }
    local result = {}
    local hasFutureAccess = Information:HasFutureAccess(player)
    local assetType = Information:GetAssetType(assetName)
    if assetType ~= "Unit" then
        for _, entry in StageDrops.Entries do
            if entry.Gamemode ~= "TowerOfGod" or entry.Asset ~= assetName or not entry.FirstTimeReward then
                continue
            end
            if entry.Update and entry.Update > Information.Update and not hasFutureAccess then
                continue
            end
            table.insert(result, { Type = "Text", Text = "Tower first-clear rewards" })
            break
        end
    end

    for tournamentName, tournament in TournamentClass.GetAll() do
        if tournamentName ~= "TowerOfGod" and tournamentName ~= "TowerOfGod_Traitless" then
            continue
        end
        local parameters = tournament.Parameters
        if parameters.Update and parameters.Update > Information.Update and not hasFutureAccess then
            continue
        end
        local found = false
        for _, milestone in parameters.Milestones or {} do
            for _, reward in milestone.Rewards or {} do
                if reward.Asset == assetName then
                    found = true
                    break
                end
            end
            if found then
                break
            end
        end
        if found then
            local label = tournamentName == "TowerOfGod_Traitless" and "Traitless Tower" or "Tower"
            table.insert(result, { Type = "Text", Text = `{label} milestone rewards` })
        end
    end
    return result
end

function Obtainments.Searchers.PortalDrops(player: Player, assetName: string): { Types.GameDropObtainment? }
    local hasFutureAccess = Information:HasFutureAccess(player)
    local assetType = Information:GetAssetType(assetName)
    local allowedFirstTimeAssets = { "Unit" }
    local isFirstTimeAllowed = table.find(allowedFirstTimeAssets, assetType)
    local portals, result = {}, {}

    for _, entry in StageDrops.Entries do
        if entry.Asset ~= assetName then
            continue
        end
        if entry.Gamemode ~= "Portal" then
            continue
        end
        if entry.FirstTimeReward and not isFirstTimeAllowed then
            continue
        end
        if entry.Update and not hasFutureAccess and entry.Update > Information.Update then
            continue
        end

        local portalName: string = entry.MapName
        local portalTier: number? = entry.ActName
        local directory = result

        if portalTier then
            local tiers = portals[portalName]
            if not tiers then
                tiers = {}
                portals[portalName] = tiers
            end

            directory = tiers[portalTier]
            if not directory then
                directory = {}
                tiers[portalTier] = directory
            end
        end

        table.insert(directory, {
            Type = "PortalDrop",
            PortalName = portalName,
            PortalTier = portalTier,

            Amount = entry.Amount,
            Chance = entry.Chance,
            Pity = entry.Pity,
            Host = entry.Host
        })
    end

    for portalName, tiers in portals do
        local tierArray = TableUtils.Keys(tiers)
        if #tierArray == 1 then
            local _, tierDrops = next(tiers)
            TableUtils.MutExtend(result, tierDrops)
        else
            table.sort(tierArray)
            table.insert(result, {
                Type = "PortalDrop",
                PortalName = portalName,
                PortalTiers = tierArray
            })
        end
    end
    return result
end

function Obtainments.Searchers.ExpeditionDrops(player: Player, assetName: string): { Types.GameDropObtainment? }
    local gamemode = "Expedition"
    local result = {}

    -- Search map resource drops
    for _, mapName in Information.Maps:GetOrderedMaps(gamemode) do
        local mapInfo = Information.Maps:GetMapData(gamemode, mapName, true) or {}
        local resourceDrop = mapInfo.ResourceDrop

        if resourceDrop == assetName then
            table.insert(result, {
                Type = "GameDrop",

                Gamemode = gamemode,
                MapName = mapName
            })
        end
    end

    -- Search node rewards
    local isNodeDrop = false

    for _, nodeInfo in Information.Expeditions.NodeTypes do
        local rewardPool = nodeInfo.RewardPool or {}

        for _, rewardEntry: Types.RewardEntry in rewardPool do
            if rewardEntry.Asset == assetName then
                isNodeDrop = true
                break
            end
        end
        if isNodeDrop then
            break
        end
    end
    if isNodeDrop then
        table.insert(result, {
            Type = "GameDrop",
            Gamemode = gamemode
        })
    end
    return result
end

function Obtainments.Searchers.EnemyDrops(player: Player, assetName: string): { Types.EnemyDropObtainment? }
    local result = {}

    for modelName, entries in EnemyDrops.Entries do
        for _, entry in entries do
            if entry.Asset ~= assetName then
                continue
            end
            if entry.FirstTimeReward then
                continue
            end

            table.insert(result, {
                Type = "EnemyDrop",

                EnemyName = entry.EnemyName,
                Amount = entry.Amount,
                Chance = entry.Chance,
                Pity = entry.Pity,

                Gamemode = entry.Gamemode or "Any",
                ActName = entry.ActName or "Any",
                MapName = entry.MapName or "Any",
                Difficulty = entry.Difficulty or "Any",
                ChallengeType = entry.ChallengeType or "Any"
            })
        end
    end

    return result
end

function Obtainments.Searchers.Quests(player: Player, assetName: string): { Types.QuestObtainment? }
    local result = {}

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return result
    end

    for category, categoryQuests in Information.Quests.Quests do
        local categoryInfo = Information.Quests.Categories[category] or {}
        local searchType = categoryInfo.ObtainmentSearch -- Manually enable obtainment search
        if not searchType then
            continue
        end

        local isQuestRequired = categoryInfo.ObtainmentQuestRequired ~= false
        local foundCategory = false

        for questName, questInfo in categoryQuests do
            if foundCategory then
                break
            end
            if not questInfo.Rewards then
                continue
            end
            if isQuestRequired and not playerClass:HasQuest(category, questName) then
                continue
            end

            for _, rewardInfo in questInfo.Rewards do
                if rewardInfo.Asset ~= assetName then
                    continue
                end

                if searchType == "Category" then
                    foundCategory = true
                    table.insert(result, {
                        Type = "Quest",
                        Amount = rewardInfo.Amount or 1,
                        QuestCategory = category
                    })
                    break
                else
                    table.insert(result, {
                        Type = "Quest",
                        Amount = rewardInfo.Amount or 1,
                        QuestCategory = category,
                        QuestName = questName
                    })
                end
            end
        end
    end

    return result
end

function Obtainments.Searchers.EventQuests(player: Player, assetName: string): { Types.EventQuestObtainment? }
    local result = {}

    for category, categoryQuests in Information.Quests.Quests do
        local categoryInfo = Information.Quests.Categories[category] or {}
        local requiredEvent = categoryInfo.RequiredEvent
        if not requiredEvent then
            continue
        end
        if categoryInfo.HideObtainment then
            continue
        end

        local isActive = Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent)
        if not isActive then
            continue
        end

        local hasReward = false

        for questName, questInfo in categoryQuests do
            if not questInfo.Rewards then
                continue
            end

            for _, rewardInfo in questInfo.Rewards do
                if rewardInfo.Asset == assetName then
                    hasReward = true
                    break
                end
            end
            if hasReward then
                break
            end
        end

        if hasReward then
            table.insert(result, {
                Type = "EventReward",
                Event = requiredEvent
            })
        end
    end

    local customEventObtainments = EventObtainments[assetName]
    if customEventObtainments then
        for _, obtainment: Types.EventQuestObtainment in customEventObtainments do
            local requiredEvent = obtainment.Event
            local isActive = Nodes.EVENT_IS_ACTIVE:InvokeSelf(requiredEvent)
            if not isActive then
                continue
            end

            table.insert(result, obtainment)
        end
    end

    return result
end

function Obtainments.Searchers.Products(player: Player, assetName: string): { Types.BannerObtainment? }
    local result, hasRewardProduct = {}, false

    for productName, productInfo in Information.Products.List do
        local rewards = productInfo.Rewards
        if not rewards then
            continue
        end

        for _, rewardInfo in rewards do
            if rewardInfo.Asset ~= assetName then
                continue
            end

            if productInfo.SubType == "Reward" then
                hasRewardProduct = true
            else
                table.insert(result, {
                    Type = "Product",
                    Amount = rewardInfo.Amount or 1,
                    Product = productName
                })
            end
        end
    end
    if hasRewardProduct then
        table.insert(result, {
            Type = "StoreReward"
        })
    end

    return result
end

function Obtainments.Searchers.Summonable(player: Player, assetName: string): { Types.BannerObtainment? }
    local playerClass = PlayerClasses[player]
    local result = {}

    local activeBanners = Nodes.GET_ACTIVE_BANNERS:InvokeSelf()

    for bannerId, bannerClass in activeBanners do
        local eventClass = Nodes.EVENT_GET:InvokeSelf(bannerId)
        if eventClass then
            if not eventClass:GetActive() then
                continue
            end

            local eventInfo = eventClass.EventInfo
            local playerData = playerClass.Replica.Data
            if not eventInfo:IsBannerVisible(playerData) then
                continue
            end
        end

        local bannerClass = Nodes.GET_ACTIVE_BANNER:InvokeSelf(bannerId)
        local bannerInfo = bannerClass and bannerClass:GetBannerInfo()
        local bannerAssets = Information:GetSummonableAssets(bannerId, bannerInfo)

        for _, asset in bannerAssets do
            if asset ~= assetName then
                continue
            end
            local assetInfo = Information:GetAsset(asset)
            local assetRarity = assetInfo.Rarity
            local rates = bannerInfo and bannerInfo.Rates[assetRarity]
            if not rates then
                continue
            end

            local chance = nil
            -- maybe need to divide on total assets of this rarity
            if typeof(rates) == "table" then
                chance = math.round(rates.Chance / (rates.Amount or 1) * 1000) / 1000
            else
                chance = rates
            end

            table.insert(result, {
                Type = "Banner",
                Banner = bannerId,
                Chance = chance
            })
        end

        local forcedPool = bannerInfo.ForcedPool
        if not forcedPool then
            continue
        end

        for rarity, rarityPool in forcedPool do
            for _, rewardEntry: Types.RewardEntry in rarityPool do
                if rewardEntry.Asset ~= assetName then
                    continue
                end

                table.insert(result, {
                    Type = "Banner",
                    Banner = bannerId,
                    Chance = rewardEntry.Chance
                })
            end
        end
    end

    return result
end

function Obtainments.Searchers.Evolutions(player: Player, assetName: string): { Types.EvolutionObtainment? }
    local result = {}

    local unevoUnitName = Evolutions:GetUnevolvedUnit(assetName)
    if not unevoUnitName then
        return result
    end

    local recipe = Evolutions:GetRecipe(assetName)
    local assets = {}

    for _, requirement in recipe.Requirements do
        local assetInfo = Information:GetAsset(requirement.Asset) or {}
        local isFusionUnit = assetInfo.Type == "Unit" and requirement.Asset ~= unevoUnitName
        if not isFusionUnit and assetInfo.SubType ~= "Evolution Material" then
            continue
        end
        if table.find(assets, requirement.Asset) then
            continue
        end
        table.insert(assets, requirement.Asset)
    end

    table.insert(result, {
        Type = "Evolution",
        UnitName = unevoUnitName,
        PrimaryAsset = if #assets == 1 then assets[1] else nil,
        RequiredAssets = assets
    })

    return result
end

function Obtainments.Searchers.Crafting(player: Player, assetName: string): { Types.EvolutionObtainment? }
    local craftingStations = Crafting:GetCraftingStations(assetName)
    local result, primaryAsset = {}, nil

    -- Primary Asset - if asset has a single required asset to craft, display in
    -- obtainment for clarity
    if #craftingStations == 1 then
        local assets = {}

        for _, craftingRecipe in Crafting:GetRecipes(assetName, craftingStations[1]) do
            for _, requirement in craftingRecipe.Requirements do
                if table.find(assets, requirement.Asset) then
                    continue
                end
                table.insert(assets, requirement.Asset)

                if #assets > 1 then
                    break
                end
            end
        end
        if #assets == 1 then
            primaryAsset = assets[1]
        end
    end

    if #craftingStations > 0 then
        table.insert(result, {
            Type = "CraftingStations",
            CraftingStations = craftingStations,
            PrimaryAsset = primaryAsset
        })
    end

    return result
end

-- Finds which season the asset is in, and sorts it and returns highest season asset is
-- found in
local function searchTournament(player: Player, tournament, assetName): (boolean, number?)
    -- Check tournament release update
    local tournamentUpdate = tournament.Parameters.Update
    if tournamentUpdate and tournamentUpdate > Information.Update then
        if not Information:HasFutureAccess(player) then
            return
        end
    end

    local seasonRewards = tournament.Parameters.Rewards
    local currentSeason = tournament.Parameters:GetCurrentSeason()

    local foundInSeasons = {}
    local totalSeasons = {}
    for name, rewardsInfo in seasonRewards do
        local seasonNum = tonumber(name:match("S(%d+)"))
        if not seasonNum then
            continue
        end
        table.insert(totalSeasons, seasonNum)

        for _, entry in rewardsInfo.Rewards do
            for _, entryData in entry do
                for _, reward in entryData.Rewards do
                    local matches = reward.Asset == assetName

                    -- seasonal
                    if not matches and reward.Seasonal then
                        for _, seasonalReward in reward.Seasonal do
                            if seasonalReward.Asset == assetName then
                                matches = true
                                break
                            end
                        end
                    end

                    -- basic match

                    if matches and not table.find(foundInSeasons, seasonNum) then
                        table.insert(foundInSeasons, seasonNum)
                    end
                    -- if reward.Asset == assetName and not table.find(foundInSeasons,
                    -- seasonNum) then table.insert(foundInSeasons, seasonNum) end
                end
            end
        end
    end

    if #foundInSeasons <= 0 then
        return false, nil
    end
    table.sort(foundInSeasons)
    table.sort(totalSeasons)

    local highest = foundInSeasons[#foundInSeasons]
    local highestIndex = table.find(totalSeasons, highest)
    local nextSeason = totalSeasons[highestIndex + 1]
    local reportedSeason = nextSeason and math.min(currentSeason, nextSeason - 1) or currentSeason
    return true, reportedSeason
end

function Obtainments.Searchers.Tournament(player: Player, assetName: string): { Types.TournamentObtainment? }
    local result = {}

    for tournamentName, tournament in TournamentClass.GetAll() do
        local found, foundSeason = searchTournament(player, tournament, assetName)
        if not found then
            continue
        end

        table.insert(result, {
            Type = "Tournament",
            Tournament = tournamentName,
            Season = foundSeason
        })
    end

    return result
end

local function searchIndex(tbl: {}, assetName: string): boolean
    for key, value in tbl do
        if typeof(value) ~= "table" then
            continue
        end

        if value.Asset == assetName then
            return true
        end

        if searchIndex(value, assetName) then
            return true
        end
    end
end

function Obtainments.Searchers.Index(player: Player, assetName: string): { Types.IndexObtainment? }
    local result = {}

    if searchIndex(Index, assetName) then
        table.insert(result, {
            Type = "Index"
        })
    end

    return result
end

function Obtainments.Searchers.Battlepass(player: Player, assetName: string, data: {}?): {}
    local result = {}
    local data = data or {}

    local assetInfo = Information:GetAsset(assetName)
    local allowedTypes = { "Skin", "Unit", "Emote", "Mount", "Accessory", "ProfileBanner" }
    local allowedSubtypes = { "AOEColor" }
    local isTypeAllowed = table.find(allowedTypes, assetInfo.Type) ~= nil
        or table.find(allowedSubtypes, assetInfo.SubType) ~= nil

    if isTypeAllowed then
        local activeBattlepasses = Nodes.GET_ACTIVE_BATTLEPASSES:InvokeSelf()
        local toCheck = {}

        -- Adds previous + active season battlepasses
        for dataKey, battlepassInfo in Battlepass.Battlepasses do
            toCheck[dataKey] = battlepassInfo
        end
        -- Adds active event battlepasses
        for dataKey, battlepass in activeBattlepasses do
            toCheck[dataKey] = battlepass.BattlepassInfo
        end

        for dataKey, battlepassInfo in toCheck do
            for level, entry in battlepassInfo.Rewards do
                for entryType, rewards in entry do
                    if rewards.Asset ~= assetName then
                        continue
                    end
                    if rewards.Data and rewards.Data.Shiny ~= data.Shiny then
                        continue
                    end

                    table.insert(result, {
                        Type = "Battlepass",
                        Season = dataKey
                    })
                end
            end
        end
    end
    return result
end

function Obtainments.Searchers.Calendar(player: Player, assetName: string, data: {}?): {}
    local result = {}
    local data = data or {}

    local assetInfo = Information:GetAsset(assetName)
    local allowedTypes = { "Skin", "Unit", "Emote", "Mount", "Accessory" }
    local allowedSubtypes = { "AOEColor" }
    local isTypeAllowed = table.find(allowedTypes, assetInfo.Type) ~= nil
        or table.find(allowedSubtypes, assetInfo.SubType) ~= nil

    if isTypeAllowed then
        for dataKey, calendarInfo in Information.Calendars do
            for day, rewards in calendarInfo.Rewards do
                for entryType, rewardEntry in rewards do
                    if rewardEntry.Asset ~= assetName then
                        continue
                    end
                    if rewardEntry.Data and rewardEntry.Data.Shiny ~= data.Shiny then
                        continue
                    end

                    table.insert(result, {
                        Type = "Calendar",
                        Calendar = dataKey,
                        Day = day
                    })
                end
            end
        end
    end
    return result
end

function Obtainments.Searchers.Lootbox(player: Player, assetName: string, data: {}?): {}
    local result = {}
    local data = data or {}

    for itemName, itemInfo in Information.Items do
        if itemInfo.SubType ~= "Lootbox" and not string.find(itemName, "ExpeditionGeode") then
            continue
        end

        local rewards = itemInfo.Rewards or {}
        local isChanceVisible = not itemInfo.ChancesHidden

        for _, rewardEntry in rewards do
            if rewardEntry.Asset ~= assetName then
                continue
            end
            if rewardEntry.Data and rewardEntry.Data.Shiny ~= data.Shiny then
                continue
            end

            table.insert(result, {
                Type = "Lootbox",
                Asset = itemName,
                Chance = isChanceVisible and rewardEntry.Chance,
                Pity = isChanceVisible and rewardEntry.Pity
            })
        end
    end
    return result
end

function Obtainments.Searchers.Custom(player: Player, assetName: string): { { any }? }
    return CustomObtainments[assetName] or {}
end

-- // Getter
function Obtainments:GetObtainments(
    player: Player,
    assetName: string,
    data: { Shiny: boolean? }
): Types.AssetObtainments
    local data = data or {}
    assert(typeof(data) == "table", `invalid data {data} {typeof(data)}`)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player Class not found for {player.Name}`)

    local itemInfo = Information:GetAsset(assetName)
    if not itemInfo or itemInfo.Unobtainable then
        return Obtainments.Searchers.Custom(player, assetName)
    end

    if not Obtainments.Cached[assetName] then
        Obtainments.Cached[assetName] = {}
    end

    local allSources = {}
    local canUpdate = playerClass:Debounce("GetObtainments", 5)

    for _, searcher in self.Searchers do
        local searcherName = debug.info(searcher, "n")
        local useCached = not isDynamic(searcherName)
        local result = {}

        -- Get cached
        if (useCached or not canUpdate) and Obtainments.Cached[assetName][searcherName] then
            result = Obtainments.Cached[assetName][searcherName]
            TableUtils.MutExtend(allSources, result)
            continue
        end

        -- Get actual value
        local success, output = pcall(searcher, player, assetName, data)
        if not success then
            warn(`[Obtainments]: Unable to find Obtainment for {assetName} in {searcherName}\n{output}`)
            continue
        end
        result = output
        Obtainments.Cached[assetName][searcherName] = result
        TableUtils.MutExtend(allSources, result)
    end

    return allSources
end

Nodes.Obtainments_GET:HandleRequest(function(player: Player, assetName: string, data: { Shiny: boolean? })
    return Obtainments:GetObtainments(player, assetName, data)
end)
