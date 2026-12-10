local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
local Information = require(ReplicatedStorage.Shared.Information)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signals = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local BannerMilestonesClass = require(script.Parent.BannerMilestonesClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("BannerData")
local random = Random.new()

local Banner = {}
Banner.__index = Banner

export type Banner = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Config: ConfigProvider.Snapshot,
        MilestonesClass: BannerMilestonesClass.Class?,

        ForcedConfigKey: string,
        BoostedConfigKey: string,

        Forced: {
            Assets: { string }?,
            EndTime: number?
        },
        Boosted: {
            Assets: { string }?,
            Chance: number?,
            EndTime: number?
        },

        Seed: number,
        Maid: Maid.Class,
        PoolChanged: Signals.Signal<>,
        Summoned: Signals.Signal<Player, number>
    },
    Banner
))

function Banner.new(bannerId: string, info): Banner
    local self = setmetatable({
        ForcedConfigKey = `BANNER_{bannerId}_FORCED`,
        BoostedConfigKey = `BANNER_{bannerId}_BOOSTED`,
        Config = ConfigProvider.getConfigAsync(),

        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                BannerID = bannerId,
                BannerInfo = info,
                CurrentPool = {}
            }
        }),

        InitialInfo = info,
        Forced = {},
        Boosted = {},
        Seed = nil,
        PoolChanged = Signals.new(),
        Summoned = Signals.new(),
        Maid = Maid.new()
    }, Banner)

    self.Seed = self:GetCurrentSeed()
    self.Maid:Add(self.PoolChanged)
    self.Maid:Add(self.Summoned)
    self.Replica:Replicate()
    return self
end

function Banner.Init(self: Banner)
    self:UpdateForcedConfig()
    self:UpdateBoostedConfig()

    local bannerId = self:GetBannerID()
    local bannerInfo = self:GetBannerInfo()
    if bannerInfo and bannerInfo.SummonMilestones then
        self.MilestonesClass = BannerMilestonesClass.new(bannerId, bannerInfo)
        self.Maid:GiveTask(self.MilestonesClass)
    end

    self.Maid:Add(task.spawn(function()
        while true do
            self:SetupBannerPool()
            self:YieldUntilRefresh()
        end
    end))

    self.Maid:Add(self.Config.UpdateAvailable:Connect(function()
        warn(`Config update available for {self.Replica.Data.BannerID}`)
        self.Config:Refresh()
    end))

    self.Maid:Add(self.Config:GetValueChangedSignal(self.ForcedConfigKey):Connect(function(newConfig)
        warn(`Config changed for {self.Replica.Data.BannerID}: `, newConfig)
        self:UpdateForcedConfig()
        self:SetupBannerPool()
    end))

    self.Maid:Add(self.Config:GetValueChangedSignal(self.BoostedConfigKey):Connect(function(newConfig)
        warn(`Config changed for {self.Replica.Data.BannerID}: `, newConfig)
        self:UpdateBoostedConfig()
        self:SetupBannerPool()
    end))
end

function Banner.UpdateForcedConfig(self: Banner)
    self.Forced = self.Config:GetValue(self.ForcedConfigKey) or {}
end

function Banner.UpdateBoostedConfig(self: Banner)
    self.Boosted = self.Config:GetValue(self.BoostedConfigKey) or {}
end

function Banner.GetBannerID(self: Banner): string
    return self.Replica.Data.BannerID
end

function Banner.GetBannerInfo(self: Banner): Types.BannerInfo
    return self.Replica.Data.BannerInfo
end

function Banner.GetCurrentPool(self: Banner): { [string]: { [number]: { [string]: any } } }
    return self.Replica.Data.CurrentPool
end

function Banner.GetCurrentPoolRaw(self: Banner): { [number]: string }
    local output = {}
    local pool = self:GetCurrentPool()
    for rarity, assets in pool do
        for _, assetInfo in assets do
            table.insert(output, assetInfo.Asset)
        end
    end
    return output
end

function Banner.GetCurrentSeed(self: Banner): number
    local bannerInfo = self:GetBannerInfo()
    local refreshTime = bannerInfo.RefreshTime

    if refreshTime then
        return math.floor(os.time() / bannerInfo.RefreshTime) + bannerInfo.Offset
    end
    return bannerInfo.Offset
end

function Banner.UpdateSeed(self: Banner): number
    self.Seed = self:GetCurrentSeed()
end

function Banner.YieldUntilRefresh(self: Banner)
    local bannerInfo = self:GetBannerInfo()
    local lastSeed = self.Seed

    repeat
        task.wait(1)
    until self:GetCurrentSeed() ~= lastSeed

    if self.Seed == lastSeed then
        self.Seed = self:GetCurrentSeed()
    end
end

function Banner.ScheduleRefresh(self: Banner, endTime: number, key: string?)
    local connection
    connection = RunService.Heartbeat:Connect(function()
        if endTime < os.time() then
            self:SetupBannerPool()
            connection:Disconnect()
            connection = nil
        end
    end)
    self.Maid[key or "ScheduledRefresh"] = connection
    return connection
end

function Banner.GetForcedAssets(self: Banner): {}
    local config = self.Forced
    if not config.Assets or not next(config.Assets) then
        return {}
    end
    if not config.EndTime then
        return {}
    end
    if config.EndTime < os.time() then
        return {}
    end

    self:ScheduleRefresh(config.EndTime, "ForcedBannerUpdate")
    return table.clone(config.Assets)
end

function Banner.GetBoostedAssets(self: Banner): ({}, number)
    local config = self.Boosted
    if not config.Assets or not next(config.Assets) then
        return {}, 0
    end
    if not config.EndTime or config.EndTime < os.time() then
        return {}, 0
    end

    self:ScheduleRefresh(config.EndTime, "BoostedBannerUpdate")
    return table.clone(config.Assets), (config.Chance or 20) / 100
end

function Banner.SetRarityMultipliers(self: Banner, rarityMultipliers: { [string]: number })
    local bannerInfo = self.InitialInfo
    local modifiedInfo = TableUtils.Copy(bannerInfo, true)
    local chanceDiff = 0

    for rarity, multiplier in rarityMultipliers do
        local rateInfo = modifiedInfo.Rates[rarity]
        if not rateInfo then
            continue
        end

        chanceDiff += rateInfo.Chance
        rateInfo.Chance *= 2
    end

    for _, rarity in Information.OrderedRarities do
        local rateInfo = modifiedInfo.Rates[rarity]
        if rateInfo then
            rateInfo.Chance -= chanceDiff
            break
        end
    end

    self.Replica:Set({ "BannerInfo" }, modifiedInfo)
    self:SetupBannerPool()
end

function Banner.ResetBannerInfo(self: Banner)
    local currentInfo = self:GetBannerInfo()
    local initialInfo = self.InitialInfo

    if currentInfo ~= initialInfo then
        self.Replica:Set({ "BannerInfo" }, initialInfo)
        self:SetupBannerPool()
    end
end

function Banner.GetSummonableAssets(self: Banner)
    local bannerId = self:GetBannerID()
    local bannerInfo = self:GetBannerInfo()
    local random = Random.new(self.Seed)

    local summonableAssets = Information:GetSummonableAssets(bannerId, bannerInfo)
    summonableAssets = table.clone(summonableAssets)
    random:Shuffle(summonableAssets)

    -- Boosted assets
    local boostedAssets, boostedChance = self:GetBoostedAssets()
    random:Shuffle(boostedAssets)

    for index, asset in boostedAssets do
        if random:NextNumber() <= boostedChance then
            -- Remove from summonable assets, to avoid dupes
            Utils:RemoveFromArray(summonableAssets, asset)

            -- Move to first index
            local oldValue = summonableAssets[index]
            summonableAssets[index] = asset
            summonableAssets[#summonableAssets + 1] = oldValue
        end
    end

    -- Force forced assets
    local forcedAssets = self:GetForcedAssets()
    random:Shuffle(forcedAssets)

    for index, asset in forcedAssets do
        -- Remove from summonable assets, to avoid dupes
        Utils:RemoveFromArray(summonableAssets, asset)

        -- Move to first index
        local oldValue = summonableAssets[index]
        summonableAssets[index] = asset
        summonableAssets[#summonableAssets + 1] = oldValue
    end

    return summonableAssets
end

function Banner.GetAssetsByRarity(self: Banner, rarity: string, amount: number?)
    local result = {}
    local summonableAssets = self:GetSummonableAssets()

    -- Add assets to result
    for _, assetName in summonableAssets do
        local assetInfo = Information:GetAsset(assetName)
        if assetInfo.Rarity ~= rarity then
            continue
        end

        if amount and #result >= amount then
            break
        end

        table.insert(result, assetName)
    end

    return result
end

function Banner.SetupBannerPool(self: Banner, usedAssets: {})
    local bannerInfo = self:GetBannerInfo()
    local newPool = {}

    if bannerInfo.ForcedPool then
        newPool = TableUtils.Copy(bannerInfo.ForcedPool, true)
    else
        for rarity, info in bannerInfo.Rates do
            local assetList = self:GetAssetsByRarity(rarity, info.Amount)

            newPool[rarity] = {}

            if bannerInfo.FeaturedRarity and bannerInfo.FeaturedRarity[rarity] then
                local totalWeight = (#assetList - 1) + 2

                for index, asset in assetList do
                    local weight = (index == 1) and 2 or 1
                    local chance = (weight / totalWeight) * 100

                    table.insert(newPool[rarity], {
                        Asset = asset,
                        Chance = chance,
                        Featured = index == 1
                    })
                end
            else
                for _, asset in assetList do
                    table.insert(newPool[rarity], {
                        Asset = asset,
                        Chance = 100 / #assetList
                    })
                end
            end
        end
    end

    self.Replica:Set({ "CurrentPool" }, newPool)
    self.PoolChanged:Fire(newPool)
end

function Banner.GetBoostableRarities(self: Banner): { string }
    local bannerInfo = self:GetBannerInfo()
    return bannerInfo.BoostableRarities or Information.BannerInfo.BoostableRarities
end

function Banner.CanSummonRarity(self: Banner, player: Player, rarity: string): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local hasShinyHunter = playerClass:HasProduct("ShinyHunterGamepass")
    local requiredLevel = if hasShinyHunter then nil else Information.BannerInfo.LevelRequirements[rarity]

    if requiredLevel and playerClass:GetPlayerLevel() < requiredLevel then
        return false
    end

    return true
end

function Banner.RollRarity(self: Banner, player: Player, luck: number): string
    local bannerInfo = self:GetBannerInfo()
    assert(bannerInfo.Rates, `Rates not found for current banner!`)

    local rarityPlan = LootPlan.newSingle()
    local boostableRarities = self:GetBoostableRarities()
    local boostedRates = Information.BannerInfo:ApplyLuckToRates(bannerInfo.Rates, luck, boostableRarities)

    for rarity, info in boostedRates do
        if not self:CanSummonRarity(player, rarity) then
            continue
        end
        rarityPlan:AddLoot(rarity, info.Chance)
    end
    return rarityPlan:GetRandomLoot()
end

function Banner.RollAsset(self: Banner, rarity: string): string
    local currentPool = self:GetCurrentPool()
    assert(currentPool[rarity], `Pool not found for {rarity} rarity!`)

    local assetPlan = LootPlan.newSingle()
    for _, assetInfo in currentPool[rarity] do
        assetPlan:AddLoot(assetInfo.Asset, assetInfo.Chance)
    end
    return assetPlan:GetRandomLoot()
end

function Banner.IncrementPity(self: Banner, player: Player, amount: number): number
    local playerClass = PlayerClasses[player]
    local bannerInfo = self:GetBannerInfo()
    local bannerId = self:GetBannerID()

    for rarity, maxPity in bannerInfo.Pity do
        local currentPity = playerClass:Get({ "BannerData", bannerId, "Pity", rarity }) or 0

        -- Defer pity update to prevent seeing pity reset before summon animation
        playerClass:ReconcilePath({ "BannerData", bannerId, "Pity" })
        playerClass:SetDeferred(
            { "BannerData", bannerId, "Pity", rarity },
            math.min(currentPity + amount, maxPity),
            0.5
        )
    end
    return playerClass:Get({ "BannerData", bannerId, "Pity" })
end

function Banner.ResetPity(self: Banner, player: Player, rarity: string)
    local playerClass = PlayerClasses[player]
    local bannerId = self:GetBannerID()

    playerClass:Set({ "BannerData", bannerId, "Pity", rarity }, 0)
end

function Banner.HandlePity(self: Banner, player: Player, rolledRarity: string)
    local bannerInfo = self:GetBannerInfo()
    local bannerId = self:GetBannerID()
    local rolledAsset = nil

    if bannerInfo.Pity then
        local currentPity = self:IncrementPity(player, 1)

        for rarity, neededPity in bannerInfo.Pity do
            if not self:CanSummonRarity(player, rarity) then
                continue
            end
            if not currentPity[rarity] or currentPity[rarity] < neededPity then
                continue
            end

            local rolledPity = bannerInfo.Pity[rolledRarity] or 0
            if neededPity > rolledPity then
                rolledRarity = rarity
                rolledAsset = self:RollAsset(rolledRarity, 1)
            end
        end

        if bannerInfo.Pity[rolledRarity] then
            self:ResetPity(player, rolledRarity)
        end
    end

    return rolledAsset, rolledRarity
end

function Banner.GetBannerLuck(self: Banner, player: Player): number
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Unable to find player class for {player.Name}`)

    local bannerInfo = self:GetBannerInfo()
    if not bannerInfo.LuckBoostAllowed then
        return 1
    end
    return playerClass:GetBannerLuckBoost()
end

function Banner.GetSummonCost(self: Banner, player: Player, summonCount: number)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Unable to find player class for {player.Name}`)

    local bannerInfo = self:GetBannerInfo()
    local bannerDiscount = playerClass:GetBannerDiscount()
    local finalCost = bannerInfo.Cost
    local minPrice = finalCost / 5 -- just in case

    if not bannerInfo.Discount then
        return finalCost * summonCount
    end
    return math.round(math.max(minPrice, finalCost - (finalCost * bannerDiscount))) * summonCount
end

function Banner.GetCurrency(self: Banner): string?
    local bannerInfo = self:GetBannerInfo()
    return bannerInfo.Currency
end

function Banner.GetShinyChance(self: Banner, player: Player, assetRarity: string): number
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Unable to find player class for {player.Name}`)

    local bannerInfo = self:GetBannerInfo()
    local baseChance = (bannerInfo.ShinyChance or Information.BannerInfo.BaseShinyChance) / 100
    local boost = playerClass:GetBannerShinyBoost(nil, assetRarity)

    if not bannerInfo.ShinyBoostAllowed then
        return baseChance
    end
    return baseChance * (1 + boost)
end

function Banner.GetTraitChance(self: Banner, player: Player): number
    return Information.BannerInfo.BaseTraitChance / 100
end

function Banner.CheckInventoryLimit(self: Banner, player: Player, summonCount: number): (boolean, { string })
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Unable to find player class for {player.Name}`)

    local bannerInfo = self:GetBannerInfo()
    local assetTypes = bannerInfo.AssetTypes or { "Unit" }
    local fullTypes = {}

    for _, assetType in assetTypes do
        local inventorySize = playerClass:GetInventoryAmount(assetType)
        local inventoryLimit = playerClass:GetInventoryLimit(assetType)
        if inventorySize + summonCount > inventoryLimit then
            table.insert(fullTypes, assetType)
        end
    end
    return #fullTypes == 0, fullTypes
end

function Banner.RollShiny(self: Banner, player: string, rolledAsset: string): boolean
    local assetType = Information:GetAssetType(rolledAsset)
    if not assetType or assetType ~= "Unit" then
        return
    end

    local assetRarity = Information:GetAssetRarity(rolledAsset)
    local shinyChance = self:GetShinyChance(player, assetRarity)
    local isShiny = random:NextNumber() <= shinyChance

    return isShiny
end

function Banner.RollTrait(self: Banner, player: Player, rolledAsset: string): string?
    local assetType = Information:GetAssetType(rolledAsset)
    if not assetType or assetType ~= "Unit" then
        return
    end

    local traitChance = self:GetTraitChance(player)
    local rolledTrait = random:NextNumber() <= traitChance

    local trait = rolledTrait and Nodes.ROLL_TRAIT:InvokeSelf() or nil
    return trait
end

function Banner.PromptResults(self: Banner, playerClass: PlayerClasses.Class, rolledAssets: { Types.AssetData })
    local bannerInfo = self:GetBannerInfo()

    if bannerInfo.SkipSummonCutscene or #rolledAssets > 10 or playerClass:GetSettingValue("FastSummon") then
        playerClass:PromptObtainedRewardSlots(rolledAssets, true)
    else
        playerClass:PromptObtainedRewards(rolledAssets, true)
    end
end

function Banner.QueueCutscenes(self: Banner, playerClass: PlayerClasses.Class, rolledAssets: { Types.AssetData })
    local bannerInfo = self:GetBannerInfo()

    -- Play summon cutscene if enabled
    if not bannerInfo.SkipSummonCutscene and not playerClass:GetSettingValue("FastSummon") then
        -- Track highest rarity asset for summon cutscene model
        local highestRarity, cutsceneAssetData

        for _, assetData in rolledAssets do
            local rarity = Information:GetAssetRarity(assetData.Asset)
            local rarityIndex = table.find(Information.OrderedRarities, rarity) or 1
            if not cutsceneAssetData or rarityIndex > highestRarity then
                highestRarity, cutsceneAssetData = rarityIndex, assetData
            end
        end

        if cutsceneAssetData then
            playerClass:QueueCutscenes({
                {
                    SceneId = "SummonCutscene",
                    Entry = { Asset = cutsceneAssetData.Asset, Data = cutsceneAssetData }
                }
            }, true)
        end
    end

    -- Play Asset-specific cutscenes
    for _, assetData in rolledAssets do
        playerClass:QueueRewardCutscene({ Asset = assetData.Asset, Data = assetData }, true)
    end
end

function Banner.SingleSummon(self: Banner, player: Player, rolledRarity: string): { {} }
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Unable to find player class for {player.Name}`)

    local bannerId = self:GetBannerID()
    local rolledAsset = self:RollAsset(rolledRarity)
    local pityAsset, pityRarity = self:HandlePity(player, rolledRarity)
    rolledRarity = pityRarity or rolledRarity
    rolledAsset = pityAsset or rolledAsset

    local isShiny = self:RollShiny(player, rolledAsset)
    local rolledTrait = self:RollTrait(player, rolledAsset)
    local assetType = Information:GetAssetType(rolledAsset)

    local assetIds, dataEntries = playerClass:AddReward(rolledAsset, nil, {
        Shiny = isShiny,
        Trait = rolledTrait
    })

    local context = {
        AssetRarity = rolledRarity,
        AssetName = rolledAsset,
        AssetType = assetType,
        Shiny = isShiny,
        BannerID = bannerId
    }
    playerClass:IncrementQuestObjective("Summon", 1, context)
    playerClass:TryAddBadges(context)

    local assetId, assetData = assetIds[1], dataEntries[1]
    local autoSellKey = if isShiny then `{rolledRarity}Shiny` else rolledRarity
    local doAutoSell = playerClass:Get({ "Settings", "AutoSell", bannerId, autoSellKey })
        and (rolledTrait == nil or playerClass:Get({ "Settings", "AutoSellTraitUnits" }))

    if doAutoSell then
        local assetType = Information:GetAssetType(rolledAsset)
        playerClass:SellAsset(assetType, assetId)

        local soldData = table.clone(assetData)
        soldData.Sold = true
        return { soldData }
    end
    return dataEntries
end

function Banner.GetSource(self: Banner): Types.RewardSource
    return {
        SourceType = "Banner",
        SourceSku = self:GetBannerID()
    }
end

function Banner.GetMaxSummonableAmount(self: Banner, player: Player): number?
    local currency = self:GetCurrency()
    local maxAmount = 1

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return maxAmount
    end

    for i = 1, 50 do
        if not self:CheckInventoryLimit(player, i) then
            break
        end

        local summonCost = self:GetSummonCost(player, i)
        if playerClass:GetAssetAmount(currency) < summonCost then
            break
        end

        maxAmount = i
    end

    return maxAmount
end

function Banner.Summon(
    self: Banner,
    player: Player,
    summonCount: number?,
    multiSummon: boolean?
): { Asset: string, AutoSold: boolean? }?
    assert(Utils:VerifyNumber(summonCount, 1, Information.BannerInfo.SummonMaxLimit, true), `Summon count not valid!`)

    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("BannerSummon", 0.5) then
        return
    end
    if playerClass:IsInGamePlace() then
        warn(`user {player.Name} is attempting to summon while in game place`)
        return
    end
    if playerClass:IsCutscenePlaying() then
        return
    end

    local summonCount = summonCount or 1
    local rolledAssets = {}

    local bannerId = self:GetBannerID()
    local currency = self:GetCurrency()

    local bannerLuck = self:GetBannerLuck(player)
    local summonCost = self:GetSummonCost(player, summonCount)
    local source = self:GetSource()

    if playerClass:GetSettingValue("SummonMax") and multiSummon then
        summonCount = self:GetMaxSummonableAmount(player)
    end

    local hasInventoryLimit, fullTypes = self:CheckInventoryLimit(player, summonCount)
    if not hasInventoryLimit then
        local concat = string.lower(table.concat(fullTypes, ", "))
        playerClass:SendWarning(`You don't have enough {concat} inventory space!`)
        return
    end

    if not playerClass:TryRemoveItem(currency, summonCost, source) then
        playerClass:SendWarning(`You don't have enough {currency} to summon!`)
        return
    end

    for i = 1, summonCount do
        local rolledRarity = self:RollRarity(player, bannerLuck)
        local dataEntries = self:SingleSummon(player, rolledRarity)
        if dataEntries then
            TableUtils.MutExtend(rolledAssets, dataEntries)
        end
    end

    local totalCount = playerClass:Get({ "BannerData", bannerId, "SummonCount" }) or 0
    playerClass:ReconcileSet({ "BannerData", bannerId, "SummonCount" }, totalCount + summonCount)

    self:QueueCutscenes(playerClass, rolledAssets)
    self:PromptResults(playerClass, rolledAssets)
    self.Summoned:Fire(player, summonCount)
    Nodes.BANNER_SUMMONED:FireSelf(bannerId, player, summonCount)
    Nodes.END_UI_NAVIGATION:FireClient(player, "SummonBanner")

    return rolledAssets :: any
end

return Banner
