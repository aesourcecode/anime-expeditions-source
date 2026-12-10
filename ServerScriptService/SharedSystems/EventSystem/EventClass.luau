local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
local Events = require(ReplicatedStorage.Shared.Information.Events)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ShopClass = require(ServerScriptService.LobbySystems.ShopSystem.ShopHandler.ShopClass)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local replicaToken = ReplicaService.Token(`EventData`)

-- Config metadata remains available after live event replication ends.
local eventInfoReplica = ReplicaService.New({
    Token = ReplicaService.Token("EventInfo"),
    Data = {}
})
eventInfoReplica:Replicate()

type DateTypeArg = { year: number?, month: number?, day: number?, hour: number?, minute: number? }
export type Config = {
    StartTimes: DateTypeArg?,
    EndTimes: DateTypeArg?
}

local LOG_DISABLED = true
local Event = {}
Event.__index = Event

export type Class = typeof(setmetatable(
    {} :: {
        Config: ConfigProvider.Snapshot,
        Replica: ReplicaService.Replica,

        EventName: string,
        EventInfo: Events.Event,
        InitialInfo: Events.Event,
        DispatchInstances: { [Instance]: Instance },
        ConfigKey: string,
        Replicated: boolean,

        Destroyed: Signal.Signal<>,
        ActiveMaid: Maid.Class,
        Maid: Maid.Class
    },
    Event
))

function Event.new(eventName: string, eventInfo: Events.Event?): Class
    local eventInfo: Events.Event = eventInfo or Events[eventName]
    local replica = ReplicaService.New({
        Token = replicaToken,
        Data = {
            EventName = eventName,
            Active = false,
            Info = {}
        }
    })
    local self = setmetatable({
        Config = ConfigProvider.getConfigAsync(),
        Replica = replica,

        EventName = eventName,
        EventInfo = eventInfo,
        InitialInfo = eventInfo,
        DispatchInstances = {},
        ConfigKey = `EVENT_{eventName}`,
        Replicated = false,

        RequestNode = Nodes[`EVENT_NODE_{replica.Id}`],
        Destroyed = Signal.new(),
        ActiveMaid = Maid.new(),
        Maid = Maid.new()
    }, Event) :: Class

    self.Maid:GiveTask(self.Destroyed)
    self.Maid:GiveTask(self.RequestNode)

    return self
end

function Event.Log(self: Class, text: string)
    if LOG_DISABLED then
        return
    end
    local eventName = self.Replica.Data.EventName
    return self:Log(`[{eventName}]: {text}`)
end
function Event.GetCurrentSchedule(self: Class): { number }
    local now = os.time()
    local currentUpdate = Information.Update
    return self.EventInfo:GetCurrentSchedule(now, currentUpdate) or {}
end
function Event.GetStartTime(self: Class): number?
    local currentSchedule = self:GetCurrentSchedule()
    return currentSchedule.StartTime
end
function Event.GetEndTime(self: Class): number?
    local currentSchedule = self:GetCurrentSchedule()
    return currentSchedule.EndTime
end
function Event.GetStartUpdate(self: Class): number?
    local currentSchedule = self:GetCurrentSchedule()
    return currentSchedule.StartUpdate
end
function Event.GetEndUpdate(self: Class): number?
    local currentSchedule = self:GetCurrentSchedule()
    return currentSchedule.EndUpdate
end
function Event.GetActive(self: Class): boolean?
    return self.Replica.Data.Active
end

function Event.GetConfig(self: Class): {}
    return self.Config:GetValue(self.ConfigKey) or {}
end
function Event.GetEventInfo(self: Class): {}
    return self.EventInfo
end

function Event.GetDirectory(self: Class): Instance
    local eventName = self.EventName
    local eventDirectory = script.Parent.Events:FindFirstChild(eventName)
    if not eventDirectory then
        eventDirectory = script
    end
    return eventDirectory
end

function Event.IsPermanent(self: Class): boolean?
    if self.Replica.Data.Permanent ~= nil then
        return self.Replica.Data.Permanent
    end
    return self.EventInfo.Permanent
end

function Event.GetVersion(self: Class): string
    local startKey = self:GetStartTime() or self:GetStartUpdate()
    local infoVersion = self.Replica.Data.Version or self.EventInfo.Version or 1
    return `v{infoVersion}k{startKey}`
end

function Event.GetRewardSource(self: Class): Types.RewardSource
    return { SourceType = "Event", SourceSku = self.EventName }
end

function Event.SetActive(self: Class, isActive: boolean)
    self.Replica:Set({ "Active" }, isActive)
end

function Event.Initialize(self: Class)
    self:UpdateInfo()
    self:UpdateActive()
    self:UpdateReplication()
    self:RegisterDispatch()

    self.Maid:Add(self.Config:GetValueChangedSignal(self.ConfigKey):Connect(function(newConfig)
        warn(`Config changed for {self.EventName}: `, newConfig)
        self:UpdateInfo()
        self:UpdateActive()
    end))

    self.Maid:Add(self.Config.UpdateAvailable:Connect(function()
        self:Log(`Config update available for {self.EventName}`)
        self.Config:Refresh()
    end))

    if not self:IsPermanent() then
        self.Maid:GiveTask(task.spawn(function()
            while true do
                self:UpdateActive()
                self:UpdateReplication()
                task.wait(5)
            end
        end))
    else
        self:SetActive(true)
        self:OnStart()
        Nodes.EVENT_STARTED:FireSelf(self.EventName)
    end
end

function Event.HandlePlayerRequest(self: Class, player: Player, requestName: string, ...)
    assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("EventRequest", 0.25) then
        return
    end

    local index = `Request_{requestName}`
    if not self[index] then
        warn(`Unknown request {requestName}`)
        return
    end
    return self[index](self, player, ...)
end

-- Automatically called once the Event becomes active
function Event.OnStart(self: Class)
    self:SetupEventQuests()
    self:SetupEventShop()
    self:SetupEventBanner()
    self:SetupEventBattlepass()

    self.ActiveMaid:GiveTask(self.Replica.OnServerEvent:Connect(function(...)
        self:HandlePlayerRequest(...)
    end))

    -- Add Node Request for RemoteFunction-like request behavior, instead of only client
    -- events
    self.ActiveMaid:GiveTask(self.RequestNode:HandleRequest(function(...)
        return self:HandlePlayerRequest(...)
    end))
end

-- Automatically called once the Event becomes inactive
function Event.OnEnd(self: Class) end

-- Returns whether or not the Event is active, defined from Config StartTimes/EndTimes,
-- StartUpdate/EndUpdate
function Event.IsActive(self: Class): boolean
    local now = os.time()
    local currentUpdate = Information.Update
    return self.EventInfo:IsActive(now, currentUpdate)
end

-- Returns whether or not the Event is visible, defined from EventInfo:IsVisible()
function Event.IsVisible(self: Class): boolean
    local now = os.time()
    local currentUpdate = Information.Update
    return self.EventInfo:IsVisible(now, currentUpdate)
end

function Event.ParseConfigValue(self: Class, key: string, value: any): any
    if string.find(key, "Time") then
        local success, result = pcall(os.time, value)

        if success and result then
            return result
        end

        warn(`Failed to parse config time value for '{key}':`, value)

        return
    end

    return value
end

function Event.FilterFutureSchedule(self: Class, schedule: {}?): {}
    if not schedule then
        return
    end
    local output = {}

    for _, scheduleInfo in schedule do
        local update = scheduleInfo.StartUpdate or Information.Update
        if update > Information.Update then
            continue
        end
        table.insert(output, scheduleInfo)
    end
    return output
end

-- Parses the event's schedule from the latest config info
function Event.ParseConfigSchedule(self: Class, config: {}?)
    local config = config or self:GetConfig()
    local schedule = config.Schedule or {}
    local output = {}

    for index, info in schedule do
        local parsedInfo = {}
        for key, value in info do
            parsedInfo[key] = self:ParseConfigValue(key, value)
        end
        output[index] = parsedInfo
    end
    return output
end

-- Returns a table of the latest config info
function Event.GetConfigInfo(self: Class, config: {}?): ({}, {})
    local config = config or self:GetConfig()
    local configInfo = {}

    for key, value in config do
        if key == "Schedule" then
            configInfo[key] = self:ParseConfigSchedule(config)
        else
            configInfo[key] = self:ParseConfigValue(key, value)
        end
    end
    return configInfo
end

-- Updates the event replica with latest config info
function Event.UpdateInfo(self: Class): {}
    local configInfo = self:GetConfigInfo()
    local eventInfo = TableUtils.Copy(self.InitialInfo)
    setmetatable(eventInfo, getmetatable(self.InitialInfo))

    self.EventInfo = TableUtils.Merge(eventInfo, configInfo)
    local publicInfo = TableUtils.Merge(configInfo, {
        Schedule = self:FilterFutureSchedule(configInfo.Schedule)
    })
    self.Replica:SetValues({ "Info" }, publicInfo)
    eventInfoReplica:Set({ self.EventName }, TableUtils.Copy(publicInfo))
    return configInfo
end

-- Updates Event.Active value, calling OnStart or OnEnd when changed
function Event.UpdateActive(self: Class)
    local isActive = self:IsActive()

    if self:GetActive() ~= isActive then
        self:SetActive(isActive)

        if isActive then
            self.ActiveMaid:DoCleaning()
            self:OnStart()
            Nodes.EVENT_STARTED:FireSelf(self.EventName)
        else
            self.ActiveMaid:DoCleaning()
            self:OnEnd()
            Nodes.EVENT_ENDED:FireSelf(self.EventName)
        end
    end
end

-- Updates replica replication, based on EventInfo:IsVisible()
function Event.UpdateReplication(self: Class)
    local isVisible = self:IsVisible()

    if self.Replicated ~= isVisible then
        self.Replicated = isVisible

        if isVisible then
            self.Replica:Replicate()
        else
            self.Replica:DontReplicate()
        end
        self:Dispatch()
    end
end

-- // Player
function Event.GetPlayerEventData(self: Class, player: Player, path: {}?): {}
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:Get(TableUtils.Extend({ "EventData", self.EventName }, path or {}))
end

function Event.SetPlayerEventData(self: Class, player: Player, path: {}, value: any)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:ReconcileSet(TableUtils.Extend({ "EventData", self.EventName }, path or {}), value)
end

function Event.IncrementPlayerEventData(self: Class, player: Player, path: {}, value: any)
    assert(Utils:VerifyNumber(value), `Value is not a number!`)
    local current = self:GetPlayerEventData(player, path) or 0
    self:SetPlayerEventData(player, path, current + value)
end

-- // Quests
function Event.GetQuestCategories(self: Class): { string }
    return self.EventInfo.QuestCategories or {}
end
function Event.GetQuestCategory(self: Class): string
    local categories = self.EventInfo.QuestCategories or {}
    return categories[1]
end
function Event.GetQuestCategoryInfo(self: Class, questCategory: string?)
    local questCategory = questCategory or self:GetQuestCategory()
    return Information.Quests:GetCategoryInfo(questCategory) or {}
end
function Event.GetQuests(self: Class, questCategory: string?): { [string]: Types.QuestInfo }
    local questCategory = questCategory or self:GetQuestCategory()
    return Information.Quests.Quests[questCategory] or {}
end

function Event.GetPlayerQuestVersion(self: Class, playerClass: PlayerClasses.Class, questCategory: string?): string?
    local questCategory = questCategory or self:GetQuestCategory()
    return playerClass:Get({ "QuestData", questCategory, "Version" })
end

function Event.GetDefaultCategoryData(self: Class, playerClass: PlayerClasses.Class, questCategory: string?)
    local questCategory = questCategory or self:GetQuestCategory()
    local categoryInfo = self:GetQuestCategoryInfo(questCategory)
    local categoryData, hasHandler = Nodes.QUEST_GET_RESET_CATEGORY_DATA:InvokeSelf(playerClass.Player, questCategory)

    if categoryInfo.DataRequired and not categoryInfo.ServerControlled and not hasHandler then
        local categoryQuests = self:GetQuests(questCategory)

        for questName, questInfo in categoryQuests do
            categoryData.Quests[questName] = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
        end
    end
    categoryData.Version = self:GetVersion()
    return categoryData
end

-- If Event's version changed, forcefully reset quest data
function Event.ShouldForceResetPlayerQuests(self: Class, playerClass: PlayerClasses.Class, questCategory: string?)
    local playerVersion = self:GetPlayerQuestVersion(playerClass, questCategory)
    local currentVersion = self:GetVersion()

    return playerVersion ~= currentVersion
end

function Event.ForceResetPlayerQuests(self: Class, playerClass: PlayerClasses.Class, questCategory: string?)
    local questCategory = questCategory or self:GetQuestCategory()
    local currentVersion = self:GetVersion()

    Nodes.QUEST_RESET_CATEGORY:InvokeSelf(playerClass.Player, questCategory)
    playerClass:ReconcileSet({ "QuestData", questCategory, "Version" }, currentVersion)
end

-- If quest category's reset time has elapsed, reset quest data
function Event.TryResetPlayerQuests(self: Class, playerClass: PlayerClasses.Class, questCategory: string?)
    local questCategory = questCategory or self:GetQuestCategory()
    local currentVersion = self:GetVersion()

    Nodes.QUEST_TRY_RESET_CATEGORY:InvokeSelf(playerClass.Player, questCategory)
    playerClass:ReconcileSet({ "QuestData", questCategory, "Version" }, currentVersion)
end

function Event.ReconcilePlayerQuests(self: Class, playerClass: PlayerClasses.Class, questCategory: string?)
    local questCategory = questCategory or self:GetQuestCategory()
    local playerCategoryData = playerClass:GetQuestCategoryData(questCategory) or {}
    local categoryData = self:GetDefaultCategoryData(playerClass, questCategory) or {}

    local reconciledData = TableUtils.Reconcile(playerCategoryData, categoryData)
    reconciledData.Quests = TableUtils.Filter(
        reconciledData.Quests,
        function(questData: Types.QuestData, questName: string): boolean
            local questInfo = Information.Quests:GetQuestInfo(questCategory, questName)
            return questInfo ~= nil
        end
    )
    playerClass:Set({ "QuestData", questCategory }, reconciledData)
end

function Event.SetupEventQuests(self: Class)
    local questCategories = self:GetQuestCategories()
    local eventDirectory = self:GetDirectory()
    local questDirectory = eventDirectory:FindFirstChild("Quests")

    for _, questCategory in questCategories do
        -- Own via Quests folder module, or via RequiredEvent matching this event (shared
        -- Information/Quests categories like HeadlinerHunt). Other events may still list
        -- a foreign category for UI (e.g. HalloweenEvent → HalloweenDoors) without
        -- resetting it.
        local categoryModule = questDirectory and questDirectory:FindFirstChild(questCategory)
        local categoryInfo = Information.Quests:GetCategoryInfo(questCategory)
        local ownsCategory = categoryModule ~= nil
            or (categoryInfo ~= nil and categoryInfo.RequiredEvent == self.EventName)
        if not ownsCategory then
            continue
        end

        if not categoryInfo then
            local success, result = pcall(require, categoryModule)
            if not success then
                warn(result)
                continue
            end

            categoryInfo = result
            self.ActiveMaid:GiveTask(Information.Quests:ReplicateCategory(questCategory, categoryInfo))
        end

        -- Assign/reset event quests
        self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
            player: Player,
            playerClass: PlayerClasses.Class
        )
            if self:ShouldForceResetPlayerQuests(playerClass, questCategory) then
                self:ForceResetPlayerQuests(playerClass, questCategory)
            else
                self:TryResetPlayerQuests(playerClass, questCategory)
            end

            self:ReconcilePlayerQuests(playerClass, questCategory)
        end))
    end
    return questCategories
end
-- If active, dispatches tagged replicated event resources. Unparents event resources when
-- inactive.
function Event.Dispatch(self: Class)
    local dispatchMaid = Maid.new()
    self.Maid.Dispatch = dispatchMaid

    for toDispatch, initialParent in self.DispatchInstances do
        if self.Replicated then
            toDispatch.Parent = initialParent
        else
            toDispatch.Parent = nil
        end
    end

    if self.Replicated then
        local eventDirectory = self:GetDirectory()
        local dispatchDirectory = eventDirectory:FindFirstChild("Dispatch")
        if not dispatchDirectory then
            return
        end

        for _, child in dispatchDirectory:GetChildren() do
            child:AddTag("Dispatch")

            dispatchMaid:GiveTask(function()
                child:RemoveTag("Dispatch")
            end)
        end
    end
end

local function isCodeResource(instance: Instance): boolean
    if not instance:IsA("ModuleScript") and not instance:IsA("Folder") then
        return false
    end

    for _, descendant in instance:GetDescendants() do
        if not descendant:IsA("ModuleScript") and not descendant:IsA("Folder") then
            return false
        end
    end
    return true
end

-- Keep definitions and code-only UI trees available for historical previews. Runtime
-- assets and the event's Dispatch directory still follow visibility.
function Event.RegisterDispatch(self: Class)
    local query = `.EventDispatch[$RequiredEvent = {self.EventName}]`
    local dispatchList = ReplicatedStorage:QueryDescendants(query)

    for _, toDispatch in dispatchList do
        if isCodeResource(toDispatch) then
            continue
        end
        self.DispatchInstances[toDispatch] = toDispatch.Parent
    end

    self:Dispatch()
end

-- // Shop

function Event.GetShopKey(self: Class): string?
    return self.EventInfo.ShopKey
end

function Event.SetupEventShop(self: Class, shopKey: string?): ShopClass.Class?
    local shopKey: string = shopKey or self:GetShopKey()
    if not shopKey or shopKey == "EventCoin" then
        return
    end

    local shopCategoryInfo = Information.Shops.EventShop
    local shopInfo = shopCategoryInfo and shopCategoryInfo[shopKey]
    if not shopInfo then
        warn(`Event {self.EventName} has an undefined ShopKey {shopKey}!`)
        return
    end

    local eventShop = Nodes.WAIT_FOR_SHOP:InvokeSelf("EventShop")
    eventShop:SetShop(shopKey, shopInfo)

    self.ActiveMaid:GiveTask(function()
        self:CleanupEventShop()
    end)
    return eventShop
end

function Event.CleanupEventShop(self: Class)
    local shopKey = self:GetShopKey()
    if not shopKey or shopKey == "EventCoin" then
        return
    end

    local eventShop = Nodes.WAIT_FOR_SHOP:InvokeSelf("EventShop")
    eventShop:SetShop(shopKey, nil)
end

-- // Battlepass
function Event.GetBattlepassKey(self: Class): string?
    return self.EventInfo.BattlepassKey
end

function Event.SetupEventBattlepass(self: Class)
    local battlepassKey = self:GetBattlepassKey()
    if not battlepassKey then
        return
    end

    Nodes.ADD_BATTLEPASS:InvokeSelf(battlepassKey)

    self.ActiveMaid:GiveTask(function()
        self:CleanupEventBattlepass()
    end)
end

function Event.CleanupEventBattlepass(self: Class)
    local battlepassKey = self:GetBattlepassKey()
    if not battlepassKey then
        return
    end

    local eventBattlepass = Nodes.GET_BATTLEPASS:InvokeSelf(battlepassKey)
    if eventBattlepass then
        eventBattlepass:Destroy()
    end
end

-- // Banner

function Event.GetBannerKey(self: Class): string?
    return self.EventInfo.Banner
end

function Event.SetupEventBanner(self: Class)
    local bannerKey = self:GetBannerKey()
    if not bannerKey then
        return
    end

    local bannerInfo = Information.BannerInfo.Banners[bannerKey]
    if not bannerInfo then
        local directory = self:GetDirectory()
        local bannerModule = directory:FindFirstChild("BannerInfo")
        if not bannerModule then
            return
        end

        local success, result = pcall(require, bannerModule)
        if success and result then
            bannerInfo = result
        else
            warn(result)
            return
        end
    end

    Nodes.INITIALIZE_BANNER:InvokeSelf(bannerKey, bannerInfo)

    self.ActiveMaid:GiveTask(function()
        self:CleanupEventBanner()
    end)
end

function Event.CleanupEventBanner(self: Class)
    local bannerKey = self:GetBannerKey()
    if not bannerKey then
        return
    end

    local eventBanner = Nodes.GET_ACTIVE_BANNER:InvokeSelf(bannerKey)
    if eventBanner then
        eventBanner:Destroy()
    end
end

-- // Boosts

function Event.GetBoost(self: Class, boostType: string?): number?
    return self.EventInfo:GetBoost(boostType)
end

function Event.Destroy(self: Class)
    eventInfoReplica:Set({ self.EventName }, nil)
    self:OnEnd()

    self.Destroyed:Fire()
    self.ActiveMaid:Destroy()
    self.Maid:Destroy()

    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

return Event
