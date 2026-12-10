local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseInfiniteEvent = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Event.BaseInfiniteEvent)
local EventInfo = require(ReplicatedStorage.Shared.Information.Events.Summer2026Event)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local InfiniteGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)
local Information = require(ReplicatedStorage.Shared.Information)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")
local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)
local SummerFishingPlayer = require(script.Summer2026EventPlayer)
local Types = require(ReplicatedStorage.Shared.Types)

local FishLootPool = require(script.FishLootPool)
local Summer2026EventHotbar = require(script.Summer2026EventHotbar)
local Summer2026EventInfo = require(ReplicatedStorage.Shared.Information.Events.Summer2026Event)

local EventMapDataKey = "Summer2026Event"
local TempestHordeBossTag = "TempestHordeBoss"
local Settings = {
    -- WaveSkipVoteDisabled = true, WaveSkipEnabled = false - script exhaustion if false.
}

local Summer2026Event = {}
Summer2026Event.__index = Summer2026Event
setmetatable(Summer2026Event, BaseInfiniteEvent)

type Summer2026Event = typeof(setmetatable({} :: {}, Summer2026Event))
export type Class = Summer2026Event & BaseInfiniteEvent.Class

function Summer2026Event.new(params: GameClass.Parameters?): Class
    local self = setmetatable(BaseInfiniteEvent.new(params) :: any, Summer2026Event) :: Class

    self.StationaryCleared = false -- stationary enemies are not active yet, after eventInfo.FishBeforeStationaryEnemyIsActive fish are caught, stationary enemies are activated
    self.StormActive = false
    self.InkerCount = 0
    self.TempestHordeActive = false
    self.TempestHordeHordeWave = nil
    self.FishCaughtThisMatch = 0
    self.FishCaught = Signal.new()

    self:SetParameters(params)
    self:UpdateMapData()

    self.Maid:GiveTask(self.GameCreated:Connect(function()
        -- reset
        self:StopStorm()
        self.Replica:Set({ "StormActive" }, false)
        self.TempestHordeActive = false
        self.TempestHordeHordeWave = nil
        self.CurrentTempestHordeOwner = nil
        self.Replica:Set({ "TempestHordeActive" }, false)
        self.FishCaughtThisMatch = 0
        self.StationaryCleared = false
        self.InkerCount = 0
        for player, gamePlayer in self.GamePlayers do
            Nodes.FISH_CANCEL_REEL:FireSelf(player, true)
            Nodes.TRY_PROMPT_TUTORIAL:FireSelf(player, Information.Tutorials.Summer2026Event)
            Nodes.APPLY_FISHING_MODIFIER:InvokeSelf(player, "Inked", nil)
            gamePlayer.HotbarClass:Reset()
            -- self:ApplyStarterHotbar(gamePlayer)
        end
    end))

    self.Maid:GiveTask(self.WaveStarted:Connect(function(waveIndex: number)
        self:TryStartStorm(waveIndex)
        self:TryEndTempestHorde(waveIndex)
        self:TryGiveAutoRod()
    end))

    self.Maid:GiveTask(self.EnemyAdded:Connect(function(enemy)
        if self.StationaryCleared and enemy:HasModifier("Stationary") then
            enemy:RemoveModifiers({ "Stationary" })
        end
    end))

    -- Harribel goes to whoever summoned the Tempest Horde when their tagged Sharkfang is
    -- defeated.
    self.Maid:GiveTask(self.EnemyKilled:Connect(function(_killer, enemy)
        if not enemy or not next(enemy) then
            return
        end
        if not enemy:HasTag(TempestHordeBossTag) then
            return
        end

        local spawnInfo = enemy.SpawnInfo
        print("spawnInfo", spawnInfo)
        local tempestHordeOwner = spawnInfo and spawnInfo.TempestHordeOwner
        if not tempestHordeOwner then
            return
        end

        local gamePlayer = self:GetGamePlayer(tempestHordeOwner)
        if not gamePlayer then
            warn(`user left the match before boss was killed.`)
            return
        end

        local rewardEntry = { Asset = "Harribel", Amount = 1 }
        gamePlayer:AddRewardDrop(rewardEntry, {
            SourceType = Enum.AnalyticsEconomyTransactionType.Gameplay,
            SourceSku = script.Name
        })
        gamePlayer.PlayerClass:PromptObtainedRewardSlots({ rewardEntry })
    end))

    return self
end

function Summer2026Event.VerifyUnitEquipped(self: Class)
    return true
end

function Summer2026Event.GetEventInfo(self: Class): {}
    return Summer2026EventInfo
end

-- Buy a random unit & place into hotbar. function
-- Summer2026Event.Request_BuyRandomUnit(self: Class, player: Player) local gamePlayer =
-- self:GetGamePlayer(player) if not gamePlayer then return end

--  if not gamePlayer.PlayerClass:Debounce("BuyRandomUnit", 0.2) then
--  gamePlayer.PlayerClass:SendWarning(`Please wait before trying again!`) return end

--  local hasEmptySlot = gamePlayer.HotbarClass:GetEmptyIndex() if not hasEmptySlot then
--  gamePlayer.PlayerClass:SendWarning(`You're hotbar is full!`) return end

--  local eventInfo = self:GetEventInfo()

--  local excludedUnits = {} for unitName in Information.Units do if not
--  gamePlayer:IsPlacementLimitAllowed(unitName) then table.insert(excludedUnits,
--  unitName) end end

--  local unitName = UnitUtils:GetRandomUnit({ Update = Information.Update, RarityChances =
--  eventInfo:GetRarityChances(), ExcludedUnits = excludedUnits, ForceEvolution = true, })
--  if not unitName then gamePlayer.PlayerClass:SendWarning(`Could not get random unit!`)
--  return end

--  local purchaseCount = gamePlayer.Replica.Data.UnitPurchaseCount or 0 local
--  randomUnitCost = eventInfo:GetRandomUnitCost(purchaseCount) if not
--  gamePlayer:HasSufficientYen(randomUnitCost) then
--  gamePlayer.PlayerClass:SendWarning(`You don't have enough Yen!`) return end

--  local unitData = gamePlayer:GetMockUnitData(unitName) local itemId, itemData =
--  gamePlayer.HotbarClass:AddItem(unitData) if not itemId then
--  gamePlayer.PlayerClass:SendWarning(`Your hotbar is full!`) return end

--  gamePlayer.Replica:Set({"UnitPurchaseCount"}, purchaseCount + 1)
--  gamePlayer:RemoveYen(randomUnitCost) end

-- Remove a unit from hotbar
function Summer2026Event.Request_TrashUnit(self: Class, player: Player, slotIndex: string)
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    local slotIndex = tostring(slotIndex)
    if not GeneralUtils:VerifyString(slotIndex) then
        return
    end

    gamePlayer.HotbarClass:ClearSlot(slotIndex)
end

function Summer2026Event.TryGiveAutoRod(self: Class)
    local wave = self:GetWave()
    if wave ~= 150 then
        return
    end

    -- Grant Auto Rod
    for player, gamePlayer in self.GamePlayers do
        local playerClass = gamePlayer.PlayerClass
        if not playerClass:HasFishingRod("AutoRod") then
            playerClass:AddFishingRod("AutoRod")
            playerClass:PromptObtainedRewardSlots({ { Asset = "AutoRod", Amount = 1 } })
        end
    end
end

function Summer2026Event.TryStartStorm(self: Class, waveIndex: number)
    if self:IsStormWave(waveIndex) then
        self:StartStorm()
        return
    end

    if self.StormActive then
        for player, gamePlayer in self.GamePlayers do
            Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(player, "SummerStormSurvive", 1)
        end
    end

    self:StopStorm()
end

function Summer2026Event.ClearStationaryEnemies(self: Class)
    if self.StationaryCleared then
        return
    end
    self.StationaryCleared = true

    for _, enemy in self.Enemies do
        if enemy:HasModifier("Stationary") then
            enemy:RemoveModifiers({ "Stationary" })
        end
    end
end

function Summer2026Event.GetFishingRarity(
    self: Class,
    player: Player,
    rodInfo: Types.AssetInfo,
    rarity: string
): { { string | Types.RewardEntry } }
    local rarityPlan = LootPlan.newSingle()
    for key, value in rodInfo do
        local rarity = string.match(key, "^GamemodeBiteLuck(%a+)$") -- ["Bite Luck (Legendary)"] = "BiteLuckLegendary",
        if not rarity or type(value) ~= "number" then
            continue
        end
        rarityPlan:AddLoot(rarity, value)
    end
    return rarityPlan:GetRandomLoot()
end

function Summer2026Event.GetFishingLootPool(
    self: Class,
    player: Player,
    rodInfo: Types.AssetInfo,
    rarity: string
): { { string | Types.RewardEntry } }
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return {}
    end

    local lootPool = FishLootPool[rarity] or {}
    return gamePlayer:GetFishLootPool(lootPool, rodInfo, rarity)
end

function Summer2026Event.GrantFishingReward(
    self: Class,
    player: Player,
    rodInfo: Types.AssetInfo,
    rewardEntry: Types.RewardEntry
): (boolean, {})
    local asset = rewardEntry.Asset
    local amount = rewardEntry.Amount or 1
    local rewards = {}
    if not self:IsActive() then
        return
    end

    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    local assetInfo = Information:GetAsset(asset)
    if assetInfo.Type == "Unit" then
        -- Grant Unit
        local unitData = gamePlayer:GetMockUnitData(asset, rewardEntry)
        local itemId, itemData = gamePlayer.HotbarClass:AddItem(unitData)
        if itemId then
            gamePlayer:ScheduleAutoPass()
        end
        return true, unitData
    end

    if asset == "ExpeditionTome" then
        -- Grant Trait Tome
        for _ = 1, amount do
            local plan = LootPlan.newSingle()
            plan:AddLootFromTable(FishLootPool.TraitChances)

            local trait = plan:GetRandomLoot()
            local traitInfo = Information.Traits:GetTraitInfo(trait)
            local itemInfo = { Asset = asset, Trait = trait, Rarity = traitInfo.Rarity }
            gamePlayer.HotbarClass:AddItem(itemInfo, 1)
            table.insert(rewards, itemInfo)
        end
        return true, rewards
    end

    if asset == "EquipmentTome" then
        -- Grant Equipment Tome
        for _ = 1, amount do
            local equipment = Information.Equipment:RollRandomEquipment()
            local itemInfo = { Asset = asset, Equipment = equipment }
            gamePlayer.HotbarClass:AddItem(itemInfo, 1)
            table.insert(rewards, itemInfo)
        end
        return true, rewards
    end

    -- Custom On*Selected → hotbar; other fish auto-sell.
    if Summer2026EventHotbar[`On{asset}Selected`] then
        for _ = 1, amount do
            local quality = Nodes.GET_FISH_QUALITY:InvokeSelf(Random.new():NextNumber())
            local length = Nodes.GET_FISH_QUALITY:InvokeSelf(Random.new():NextNumber())
            local itemInfo = {
                Asset = asset,
                Quality = math.ceil(quality * 100) / 100,
                Length = math.ceil(length * 100) / 100
            }
            local itemId, itemData = gamePlayer.HotbarClass:AddItem(itemInfo, 1)
            table.insert(rewards, itemInfo)
            if not itemId then
                gamePlayer.HotbarClass:ConsumeFish(asset)
                gamePlayer.PlayerClass:SendWarning(`Automatically consumed fish because hotbar is full!`)
            end
        end
        return true, rewards
    end

    if assetInfo.SubType == "Fish" then
        for _ = 1, amount do
            gamePlayer.HotbarClass:ConsumeFish(asset)
            table.insert(rewards, { Asset = asset })
        end
        return true, rewards
    end

    return false, rewards
end

function Summer2026Event.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = parameters or self:GetParameters()
    local mapData = Information.Maps:GetMapData("Event", EventMapDataKey) or {}
    local actData = Information.Maps:GetActData("Event", EventMapDataKey) or {}

    self.MapData = mapData
    self.ActData = actData
    self.Waves = actData.Waves or mapData.Waves

    self:SetMaxWave(nil)
    self:UpdateScaling()
    self:ConnectResistances()
    self:SetupModifiers()
    self:SetSettings(Settings)

    self.Maid:GiveTask(self.WaveStarted:Connect(function(waveIndex: number)
        self:TryWarnHorde(waveIndex)
    end))
end

-- function Summer2026Event.UpdateScaling(self: Class, parameters) local parameters =
-- parameters or self:GetParameters() local scalingInfo =
-- Information.Maps:GetMapScaling(parameters) if not scalingInfo or not next(scalingInfo)
-- then return end

--  self.Scaling = scalingInfo end

-- Override GetEnemySpawnPath function Summer2026Event.GetEnemySpawnPath(self: Class,
-- batch: {}) if batch.Path then return batch.Path end return
-- self.MapClass:GetRandomPath() end

function Summer2026Event.IsStormWave(self: Class, waveIndex: number)
    local interval = self.MapData.HordeInterval
    local duration = self.MapData.StormDurationWaves or 5
    if not interval or waveIndex <= 0 then
        return false
    end
    local lastHordeWave = math.floor(waveIndex / interval) * interval
    return lastHordeWave > 0 and (waveIndex - lastHordeWave) < duration
end

function Summer2026Event.StartStorm(self: Class)
    if self.StormActive then
        return
    end
    self.Replica:Set({ "StormActive" }, true)
    self.StormActive = true
    print("storm started on wave", self:GetWave())
    self.GameMaid.StormWetLoop = task.spawn(function()
        while self.StormActive and self:IsActive() do
            self:ApplyStormWet()
            self.TimeManager:Wait(self.MapData.StormWetInterval or 10)
        end
    end)
end
function Summer2026Event.StopStorm(self: Class)
    if not self.StormActive then
        return
    end
    self.Replica:Set({ "StormActive" }, false)

    self.StormActive = false
    self.GameMaid.StormWetLoop = nil
    print("storm ended on wave", self:GetWave())
end

function Summer2026Event.ApplyStormWet(self: Class)
    local effectClass = StatusEffectClass.GetClass("Wet")
    local wetDuration = self.MapData.StormWetDuration or 60
    for _, enemy in self.Enemies do
        if not enemy or not next(enemy) or not enemy.Alive then
            continue
        end
        local statusEffect = effectClass.new(enemy, {
            EffectName = "Wet",
            IgnoreCooldown = true,
            IgnoreApplyCount = true,
            Duration = wetDuration,
            TimeManager = enemy.TimeManager
        })
        if statusEffect:CanApply() then
            statusEffect:Apply()
        else
            statusEffect:Destroy()
        end
    end
end

function Summer2026Event.ModifyEnemySpawnInfo(self: Class, info: {})
    local tags = info.Tags or {}
    if not table.find(tags, TempestHordeBossTag) then
        return info
    end

    if not self.CurrentTempestHordeOwner then
        return info
    end

    info.TempestHordeOwner = self.CurrentTempestHordeOwner

    return info
end

function Summer2026Event.TryEndTempestHorde(self: Class, waveIndex: number)
    if not self.TempestHordeActive or not self.TempestHordeHordeWave then
        return
    end

    local duration = self.MapData.StormDurationWaves or 5
    local lastStormWave = self.TempestHordeHordeWave + duration - 1
    if waveIndex <= lastStormWave then
        return
    end

    self.TempestHordeActive = false
    self.TempestHordeHordeWave = nil
    if self.CurrentTempestHordeOwner then
        self.CurrentTempestHordeOwner = nil
    end
    self.Replica:Set({ "TempestHordeActive" }, false)
end

function Summer2026Event.IsHordeWave(self: Class, waveIndex: number)
    local interval = self.MapData.HordeInterval
    local hordes = self.MapData.HordeWaves

    if hordes and waveIndex > 0 and waveIndex % interval == 0 then
        return true
    end

    return false
end

function Summer2026Event.CanActivateTempestHorde(
    self: Class,
    player: Player,
    skipValidation: boolean?
): (boolean, string?)
    if not self:IsActive() then
        return false, "You can only use this during a match."
    end

    if skipValidation then
        return true
    end

    if self.TempestHordeActive then
        return false, "Tempest Horde already active for this storm."
    end

    local waveIndex = self:GetWave()
    local interval = self.MapData.HordeInterval
    local warnAhead = self.MapData.HordeWarnWaves or 5

    if self:IsStormWave(waveIndex) then
        return true
    end

    local nextHordeWave = math.ceil(waveIndex / interval) * interval
    local wavesLeft = nextHordeWave - waveIndex
    if wavesLeft > 0 and wavesLeft <= warnAhead then
        return true
    end

    return false, "Can only use during a storm or before the next horde."
end

function Summer2026Event.ActivateTempestHorde(self: Class, player: Player, skipValidation: boolean?): (boolean, string?)
    local canUse, reason = self:CanActivateTempestHorde(player, skipValidation)
    if not canUse then
        return false, reason
    end

    self.TempestHordeActive = true
    self.CurrentTempestHordeOwner = player

    local waveIndex = self:GetWave()
    local interval = self.MapData.HordeInterval
    if self:IsStormWave(waveIndex) then
        self.TempestHordeHordeWave = math.floor(waveIndex / interval) * interval
    else
        self.TempestHordeHordeWave = math.ceil(waveIndex / interval) * interval
    end

    print(`{player.Name} summoned the Tempest Horde on wave {waveIndex}.`)

    self.Replica:Set({ "TempestHordeActive" }, true)

    self:SendGameWarning({
        Text = "Tempest Horde!",
        SubText = "The storm intensifies!",
        Duration = 4,
        UseOsTime = true
    })
    return true
end

function Summer2026Event.Request_ActivateTempestHordeDev(self: Class, player: Player)
    if not RunService:IsStudio() then
        return
    end

    self:ActivateTempestHorde(player, true)
end

function Summer2026Event.GetStormWaveOffset(self: Class, waveIndex: number): number?
    local interval = self.MapData.HordeInterval
    if not interval or waveIndex <= 0 then
        return nil
    end

    local lastHordeWave = math.floor(waveIndex / interval) * interval
    if lastHordeWave <= 0 then
        return nil
    end

    return waveIndex - lastHordeWave
end

function Summer2026Event.GetWaveEnemies(self: Class, waveIndex: number)
    if self.TempestHordeActive and self:IsStormWave(waveIndex) then
        local interval = self.MapData.HordeInterval
        local offset = waveIndex - math.floor(waveIndex / interval) * interval
        local tempestWaves = self.MapData.TempestHordeWaves
        return tempestWaves and tempestWaves[offset + 1]
    end

    local interval = self.MapData.HordeInterval
    local hordes = self.MapData.HordeWaves

    if self:IsHordeWave(waveIndex) then
        local hordeNumber = waveIndex / interval
        local hordeIndex = ((hordeNumber - 1) % #hordes) + 1

        return hordes[hordeIndex]
    end

    return InfiniteGamemode.GetWaveEnemies(self, waveIndex) -- expedition does it like this... i don't like it either
end

function Summer2026Event.TryWarnHorde(self: Class, waveIndex: number)
    local interval = self.MapData.HordeInterval
    local warnAhead = self.MapData.HordeWarnWaves or 5
    if not self.MapData.HordeWaves or not interval then
        return
    end

    -- horde wave is starting now
    if waveIndex > 0 and waveIndex % interval == 0 then
        self:SendGameWarning({
            Text = "Horde Incoming!",
            SubText = "A storm has rolled in with a large enemy force!",
            Duration = 4,
            UseOsTime = true
        })
        return
    end

    -- warn horde will come soon
    local nextHordeWave = math.ceil(waveIndex / interval) * interval
    local wavesLeft = nextHordeWave - waveIndex
    if wavesLeft ~= warnAhead then
        return
    end

    self:SendGameWarning({
        Text = "Horde Coming Soon!",
        SubText = `A large enemy force arrives in {wavesLeft} waves`,
        Duration = 4,
        UseOsTime = true
    })
end

-- function Summer2026Event.GetStageRewards(self: Class, player: Player): {
-- Types.RewardEntry } local rewards = GameClass.GetStageRewards(self, player) local
-- output = {}

--  for _, rewardEntry in rewards do if rewardEntry.Asset == "UnitEXP" then continue end
--  table.insert(output, rewardEntry) end return output end

-- function Summer2026Event.GetWaveRewards(self: Class, player: Player, wave: number?): {
-- Types.RewardEntry } local rewards = GameClass.GetWaveRewards(self, player, wave) local
-- output = {}

--  for _, rewardEntry in rewards do if rewardEntry.Asset == "UnitEXP" then continue end
--  table.insert(output, rewardEntry) end return output end

function Summer2026Event.OnRewardCutscene(self: Class, player: Player, isVictory: boolean, gameResultData: {})
    if not isVictory then
        return
    end

    local gamePlayerClass = self:GetGamePlayer(player)
    -- gamePlayerClass.PlayerClass:QueueCutscenes({ { SceneId =
    -- "DragonBallBallingCutscene" } }, true)
end

function Summer2026Event.RecordFishCaught(self: Class)
    self.FishCaughtThisMatch += 1
    self.FishCaught:Fire(self.FishCaughtThisMatch)

    if self.FishCaughtThisMatch >= EventInfo.FishBeforeStationaryEnemyIsActive then
        self:ClearStationaryEnemies()
    end
end

function Summer2026Event.HasNextStage(self: Class) --called automatically
    return false
end

function Summer2026Event.OnUnitPlaced(self: Class) end

-- function Summer2026Event.CanPlayerFish(self: Class, player: Player): (boolean, string?)
-- if self.StormActive then return false, `You can't fish during a storm!` end

--  return GameClass.CanPlayerFish(self, player) end

function Summer2026Event._CreateGamePlayer(self: Class, player: Player)
    local parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = not self:IsActive(),
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self
    } :: SummerFishingPlayer.Parameters
    return SummerFishingPlayer.new(player, parameters)
end

function Summer2026Event._AddGamePlayer(self: Class, player: Player)
    local gamePlayer = GameClass._AddGamePlayer(self, player)
    -- self:ApplyStarterHotbar(gamePlayer)
    Nodes.TRY_PROMPT_TUTORIAL:FireSelf(player, Information.Tutorials.Summer2026Event)

    -- On Unit placed
    self.Maid:Add(gamePlayer.UnitPlaced:Connect(function(unit)
        self:OnUnitPlaced(unit :: {})
    end))

    return gamePlayer
end

-- function Summer2026Event.ApplyStarterHotbar(self: Class, gamePlayer) local pool = {
-- "WaterMagicianEVO", "YamamotoEVO", "HarribelEVO", "SparkleEVO", "CrocodileEVO",
-- "WeatherEVO" } local picked = pool[math.random(1, #pool)]

--  local mockUnitData = gamePlayer:GetMockUnitData(picked, nil, { IsStartingUnit = true
--  }) gamePlayer.HotbarClass:SetTeam({ --[1] = { Asset = picked, Data = mockUnitData },
--  }) gamePlayer.Replica:Set({"UnitPurchaseCount"}, 0)
--  gamePlayer:ToggleUnitManagement(false) end

return Summer2026Event
