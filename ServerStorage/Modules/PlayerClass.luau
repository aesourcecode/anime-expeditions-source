local BadgeService = game:GetService("BadgeService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ArgumentGuard = require(ReplicatedStorage.Nodes.ArgumentGuard)
local Information = require(ReplicatedStorage.Shared.Information)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local LootboxRewards = require(ReplicatedStorage.Shared.LootboxRewards)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
const PlayerCooldowns = require("./PlayerCooldowns")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local SessionRewardTracker = require(ServerStorage.Modules.SessionRewardTracker)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Utils = require(ReplicatedStorage.Shared.Utils)

local playerClasses = {}
local sessionReplicaToken = ReplicaServer.Token("SessionData")
-- Resolved at call time, so the current task, clock and Utils are always used.
const COOLDOWN_BOUNDARIES: PlayerCooldowns.Boundaries = {
    Clock = function()
        return os.clock()
    end,
    Delay = function(duration, callback)
        return task.delay(duration, callback)
    end,
    GenerateId = function()
        return HttpService:GenerateGUID()
    end,
    Trim = function(value, decimals)
        return Utils:TrimNumber(value, decimals)
    end
}
local random = Random.new()
local currentId = 0

type Self = {
    Player: Player,
    Name: string,
    DisplayName: string,

    CurrentGameId: string?,
    SessionRewardTracker: SessionRewardTracker.Class?,
    Replica: ReplicaServer.Replica,
    SessionReplica: ReplicaServer.Replica,
    DeferredThreads: { [string]: thread },
    DebounceKeys: { [string]: any },
    DebounceTimes: { [string]: number },
    PendingKeys: { [string]: number },
    GameJoined: Signal.Signal<string>,
    GameLeft: Signal.Signal<string>,

    UnitEquipped: Signal.Signal<Types.UnitID, number>,
    UnitUnequipped: Signal.Signal<Types.UnitID, number>,
    UnitChanged: Signal.Signal<Types.UnitID>,
    UnitRemoved: Signal.Signal<Types.UnitID>,
    OnDataChanged: Signal.Signal<string, { string }, any>,
    Maid: Maid.Class
}

local PlayerClass = {}
PlayerClass.__index = PlayerClass
export type Class = typeof(setmetatable({} :: Self, PlayerClass))

local usePocketRift: ((Class) -> ())? = nil

function PlayerClass.configurePocketRift(use: (Class) -> ())
    assert(type(use) == "function", "Pocket rift use must be a function.")
    usePocketRift = use
end

function PlayerClass.new(player: Player, replica: ReplicaServer.Replica)
    local self: Class = setmetatable({
        Player = player,
        Name = player.Name,
        DisplayName = player.DisplayName,
        Replica = replica,
        SessionReplica = ReplicaServer.New({
            Token = sessionReplicaToken,
            Data = {}
        }),
        DeferredThreads = {},
        PendingKeys = {},
        DebounceKeys = {},
        DebounceTimes = {},
        RegisteredCallbacks = {},

        GameJoined = Signal.new(),
        GameLeft = Signal.new(),

        UnitEquipped = Signal.new(),
        UnitUnequipped = Signal.new(),
        UnitChanged = Signal.new(),
        UnitRemoved = Signal.new(),

        FishingRodEquipped = Signal.new(),
        FishingRodUnequipped = Signal.new(),

        OnDataChanged = Signal.new(),
        Maid = Maid.new()
    }, PlayerClass)

    self.SessionReplica:Subscribe(player)
    self.Maid:GiveTask(self.GameJoined)
    self.Maid:GiveTask(self.GameLeft)

    self.Maid:GiveTask(self.UnitEquipped)
    self.Maid:GiveTask(self.UnitUnequipped)
    self.Maid:GiveTask(self.UnitChanged)
    self.Maid:GiveTask(self.UnitRemoved)

    self.Maid:GiveTask(self.FishingRodEquipped)
    self.Maid:GiveTask(self.FishingRodUnequipped)

    playerClasses[player] = self

    return self
end

function PlayerClass.Initialize(self: Class)
    local joinTime = os.time()
    self:RawSet({ "LastLogin" }, joinTime)
    self:UpdateSessionBoosts()
    self:RefreshQuestStateObjective("OwnAsset")
    self:RefreshQuestStateObjective("OwnExpeditionBuilding")
    self:RefreshQuestStateObjective("IndexData")
    self:UpdateCounterTrackers()
    Nodes.HANDLE_ROLE_REWARDS:InvokeSelf(self.Player)

    Nodes.LOG_ONBOARDING_EVENT:FireSelf(self.Player, 1, "Joined Game")

    -- Save logout time on leave
    self.Maid:GiveTask(function()
        local currentTime = os.time()
        local totalPlaytime = self:Get({ "Stats", "TotalPlaytime" })
        self:RawSet({ "Stats", "TotalPlaytime" }, totalPlaytime + (currentTime - joinTime))
        self:RawSet({ "LastLogout" }, currentTime)
    end)
end

-- // General
function PlayerClass.GetPlayerData(self: Class): Types.PlayerData
    return self.Replica.Data
end
function PlayerClass.GetLoginTime(self: Class): number
    return self:Get({ "LastLogin" }) or os.time()
end
function PlayerClass.GetLastLogoutTime(self: Class): number
    return self:Get({ "LastLogout" }) or os.time()
end
function PlayerClass.GenerateID(self: Class): number
    currentId += 1
    return currentId
end
function PlayerClass.IsTrusted(self: Class): boolean
    return Information:IsTrusted(self.Player)
end
function PlayerClass.IsWikiTrusted(self: Class): boolean
    return Information:IsWikiTrusted(self.Player)
end
function PlayerClass.HasGroupRole(self: Class, role: Information.GroupRole): boolean
    return Information:HasGroupRole(self.Player, role)
end
function PlayerClass.HasGroupRank(self: Class, rank: number): boolean
    return Information:HasGroupRank(self.Player, rank)
end

-- Teleports the player to the specified cframe. If transition is true, plays the black
-- screen transition animation before teleporting
type TeleportParameters = {
    CameraZoom: number?,
    CameraOrientation: Vector3?,
    DisableTransition: boolean?,
    CloseAllMenus: boolean?,
    MapParameters: {}?,
    AreaName: string?
}

function PlayerClass.TeleportCFrame(self: Class, cframe: CFrame, parameters: TeleportParameters?)
    local parameters: TeleportParameters = parameters or {}
    local transitionCleanup

    Nodes.DISMOUNT_IF_GROUP_MOUNT:FireSelf(self.Player)

    if not parameters.DisableTransition then
        transitionCleanup = self:PromptScreenTransition({
            Duration = 0.6,
            QueueData = parameters.MapParameters
        })
        task.wait(0.6)

        if parameters.CloseAllMenus then
            Nodes.CLOSE_ALL_MENUS:FireClient(self.Player)
        end
    end

    local character: Model = Utils:GetValidCharacter(self.Player)
    if character then
        character:PivotTo(cframe)
    end
    if parameters.CameraZoom then
        Nodes.PLAYER_SET_CAMERA_ZOOM:FireClient(self.Player, parameters.CameraZoom)
    end
    if parameters.CameraOrientation then
        Nodes.PLAYER_SET_CAMERA_ORIENTATION:FireClient(self.Player, parameters.CameraOrientation)
    end
    if parameters.AreaName then
        Nodes.PLAYER_TELEPORTED_TO_AREA:Fire(self.Player, parameters.AreaName)
    end
    if transitionCleanup then
        transitionCleanup()
    end
end

function PlayerClass.TryAddBadges(self: Class, context: {})
    local badgesToAdd = {}

    for badgeName, badgeConditions in Information.Badges.Conditions do
        local valid = true
        for key, value in badgeConditions do
            -- if not context[key], this will treat context.Locked = false as true and
            -- valid will become false
            if context[key] ~= value then
                valid = false
                break
            end
        end

        if valid then
            table.insert(badgesToAdd, badgeName)
        end
    end

    if #badgesToAdd > 0 then
        for _, badge in badgesToAdd do
            task.spawn(function()
                self:AddBadgeAsync(badge)
            end)
        end
    end
end

function PlayerClass.AddBadgeAsync(self: Class, badgeName: string): boolean?
    local userId = self.Player.UserId
    local badgeInfo = Information.Badges.List[badgeName] or {}

    local badgeId = badgeInfo.Id
    local relatedTitle = badgeInfo.Title

    if not badgeId then
        warn(`Unable to find badge: {badgeName}`)
        return
    end

    if relatedTitle and Information:GetAsset(relatedTitle) then
        self:AddTitle(relatedTitle)
    end

    if BadgeService:UserHasBadgeAsync(userId, badgeId) then
        return
    end

    local success, result = pcall(function()
        return BadgeService:AwardBadgeAsync(userId, badgeId)
    end)

    if not success then
        warn(result)
        return
    end

    return true
end

function PlayerClass.IncrementStat(self: Class, stat: string, amount: number?, forceReplicate: boolean?)
    local currentValue = self:Get({ "Stats", stat }) or 0
    local amount = amount or 1
    local newValue = currentValue + amount

    if forceReplicate or Information.PublicPlayerStats[stat] then
        self:Set({ "Stats", stat }, newValue)
    else
        self:RawSet({ "Stats", stat }, newValue)
    end

    -- self:IncrementQuestObjective(`PlayerStat_{stat}`, 1, { NewValue = newValue,
    -- IncrementAmount = amount, })
end

-- // Data Replica
function PlayerClass.Set(self: Class, path: { string }, value: any)
    self.Replica:Set(path, value)
    self.OnDataChanged:Fire("Set", path, value)
end
function PlayerClass.SetValues(self: Class, path: { string }, values: { [string]: any })
    self.Replica:SetValues(path, values)
    self.OnDataChanged:Fire("SetValues", path, values)
end
function PlayerClass.TableInsert(self: Class, path: { string }, value: any)
    local index = self.Replica:TableInsert(path, value)
    self.OnDataChanged:Fire("TableInsert", path, value, index)
end
function PlayerClass.TableRemove(self: Class, path: { string }, index: number)
    local value = self.Replica:TableRemove(path, index)
    self.OnDataChanged:Fire("TableRemove", path, value, index)
end
function PlayerClass.Write(self: Class, functionName: string, ...: any)
    return self.Replica:Write(functionName, ...)
end
function PlayerClass.RawSet(self: Class, path: { string }, value: any)
    ReplicaUtils:RawSet(self.Replica, path, value)
    self.OnDataChanged:Fire("Set", path, value)
end
function PlayerClass.RawSetValues(self: Class, path: { string }, values: { [string]: any })
    local directory = self:GetPlayerData()

    for index, key in path do
        directory = directory[key]
    end

    for key, value in values do
        directory[key] = value
    end

    self.OnDataChanged:Fire("SetValues", path, values)
end
function PlayerClass.SetDeferred(self: Class, path: { string }, value: any, deferTime: number?)
    ReplicaUtils:SetDeferred(self.Replica, path, value, deferTime)
    self.OnDataChanged:Fire("Set", path, value)
end

function PlayerClass.CancelDeferred(self: Class, path: { string })
    ReplicaUtils:CancelDeferred(self.Replica, path)
end

function PlayerClass.Get(self: Class, path: { string })
    return ReplicaUtils:Get(self.Replica, path)
end
function PlayerClass.ReconcilePath(self: Class, path: { string })
    return ReplicaUtils:ReconcilePath(self.Replica, path)
end
function PlayerClass.ReconcileSet(self: Class, path: { string }, value: any)
    ReplicaUtils:ReconcileSet(self.Replica, path, value)
    self.OnDataChanged:Fire("Set", path, value)
end

function PlayerClass.OnDataChange(
    self: Class,
    listenPath: { string },
    callback: (newValue: any) -> ()
): Signal.Connection
    return self.OnDataChanged:Connect(function(_, changedPath: { string })
        for index = 1, math.min(#changedPath, #listenPath) do
            if changedPath[index] ~= listenPath[index] then
                return
            end
        end

        local newValue = self:Get(listenPath)
        callback(newValue)
    end)
end

--[[
assuming teleports don't fail, this checks to see if user is in a separate game instance
]]
function PlayerClass.IsInGamePlace(self: Class): boolean
    local joinData = self.Player:GetJoinData()
    local teleportData = joinData and joinData.TeleportData
    local isGameJoin = teleportData and teleportData.QueueData
    local isFriendJoining = teleportData and teleportData.JoinedFriend
    return isFriendJoining or isGameJoin
end
--[[
checks to see if user is in a game zone, this could mean in a game place, it could also
mean the showcase area
]]
function PlayerClass.IsInGame(self: Class): boolean
    return self.CurrentGameId ~= nil
end

function PlayerClass.IsInActiveGame(self: Class): boolean
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(self.Player)
    return currentGame and currentGame:IsActive()
end

function PlayerClass.Pending(self: Class, key: string): boolean
    return PlayerCooldowns.pending(self :: any, key)
end

function PlayerClass.SetPending(self: Class, key: string, value: boolean)
    PlayerCooldowns.setPending(self :: any, key, value)
end

function PlayerClass.Debounce(self: Class, key: string, debounceTime: number?, callback: () -> ()?): boolean
    return PlayerCooldowns.debounce(self :: any, key, debounceTime, callback)
end

function PlayerClass.SetDebounce(self: Class, key: string, debounceTime: number)
    PlayerCooldowns.setDebounce(self :: any, COOLDOWN_BOUNDARIES, key, debounceTime)
end
-- Returns the elapsed time since the specified key's debounce started. If no debounce,
-- returns 0.
function PlayerClass.GetDebounceElapsed(self: Class, key: string): number
    return PlayerCooldowns.getDebounceElapsed(self :: any, COOLDOWN_BOUNDARIES, key)
end

function PlayerClass.GetDebounceCooldown(self: Class, key: string, debounceTime: number): number?
    return PlayerCooldowns.getDebounceCooldown(self :: any, COOLDOWN_BOUNDARIES, key, debounceTime)
end

-- // Session Replica - Temporary data tied to this session only
function PlayerClass.SessionGet(self: Class, path: { string })
    local value = self.SessionReplica.Data

    for index, key in path do
        if index < #path then
            if type(value[key]) == "table" then
                value = value[key]
            else
                return
            end
        else
            return value[key]
        end
    end
end

function PlayerClass.SessionSet(self: Class, path: { string }, value: any)
    return self.SessionReplica:Set(path, value)
end

function PlayerClass.SessionSetValues(self: Class, path: { string }, values: { [string]: any })
    return self.SessionReplica:SetValues(path, values)
end

function PlayerClass.SessionReconcilePath(self: Class, path: { string })
    local currentValue, currentPath = self.SessionReplica.Data, {}

    for _, key in path do
        table.insert(currentPath, key)

        if currentValue[key] == nil then
            self:SessionSet(currentPath, {})
        end

        currentValue = currentValue[key]
    end
    return currentValue
end
function PlayerClass.SessionReconcileSet(self: Class, path: { string }, value: any)
    local reconcilePath = table.clone(path)
    table.remove(reconcilePath)

    self:SessionReconcilePath(reconcilePath)
    self:SessionSet(path, value)
end

-- // Products
function PlayerClass.GetProducts(self: Class): {}
    return self:Get({ "Products" }) or {}
end

function PlayerClass.GetGiftedProducts(self: Class): {}
    return self:Get({ "GiftedProducts" }) or {}
end

-- Return's a product key that could be changed via PurchaseResetKey
function PlayerClass.GetProductKey(self: Class, productKey: string): string
    local productInfo = Information.Products.List[productKey]
    if productInfo and productInfo.PurchaseResetKey then
        productKey = productKey .. productInfo.PurchaseResetKey
    end
    return productKey
end

function PlayerClass.GetProductData(self: Class, productKey: string)
    local products = self:GetProducts()
    local resetProductKey = self:GetProductKey(productKey)
    return products[resetProductKey]
end

function PlayerClass.HasProduct(self: Class, productKey: string)
    return (self:GetProductData(productKey))
end

function PlayerClass.IsProductExpired(self: Class, productKey: string): boolean
    local productData = self:GetProductData(productKey)
    local productInfo = Information.Products.List[productKey]
    if not productData then
        return false
    end

    local expireTime: number? = productData.ExpireTime
    return expireTime ~= nil and os.time() >= expireTime
end

function PlayerClass.GetProductPurchaseAmount(self: Class, productKey: string)
    local products = self:GetProducts()
    local resetProductKey = self:GetProductKey(productKey)

    if not products[resetProductKey] then
        return 0
    end
    return products[resetProductKey].Count or 0
end

function PlayerClass.ApplyProductPurchase(self: Class, productKey: string)
    local products = self:GetProducts()
    local resetProductKey = self:GetProductKey(productKey)
    local product = products[resetProductKey] or {}

    product.Count = (product.Count or 0) + 1
    product.LastPurchase = os.time()

    self:Set({ "Products", productKey }, product)
    self:UpdateSessionBoosts()
end

function PlayerClass.AddGiftedProduct(self: Class, productKey: string, giftedUserId: number)
    local resetProductKey = self:GetProductKey(productKey)
    local giftedProducts = self:GetGiftedProducts()
    local product = giftedProducts[resetProductKey] or {}

    product.Count = (product.Count or 0) + 1
    product.Users = product.Users or {}
    product.LastPurchase = os.time()
    table.insert(product.Users, giftedUserId)

    self:Set({ "GiftedProducts", resetProductKey }, product)
end

function PlayerClass.GetProductsTotalMulti(self: Class, effectName: string): (number, { [string]: number })
    local products = table.clone(self:GetProducts())
    local totalMulti = 0
    local sources = {}

    -- Insert mock Premium product
    if self:HasRobloxPlus() then
        products.RobloxPremium = true
    end

    for productName in products do
        local productInfo = Information.Products.List[productName]
        local productEffects = productInfo and productInfo.Effects
        local effect = productEffects and productInfo.Effects[effectName]
        if not effect or not tonumber(effect) then
            continue
        end

        local boost = effect / 100
        sources[productName] = boost
        totalMulti += boost
    end

    return totalMulti, sources
end

function PlayerClass.GetEventsTotalMulti(self: Class, effectName: string): (number, { [string]: number })
    local events = Nodes.EVENT_GET_ALL:InvokeSelf()
    local totalMulti = 0
    local sources = {}

    for eventName, eventClass in events do
        if not eventClass:GetActive() then
            continue
        end

        local eventEffects = eventClass.EventInfo and eventClass.EventInfo.Boosts
        local effect = eventEffects and eventEffects[effectName]
        if not effect or not tonumber(effect) then
            continue
        end

        local boost = effect / 100
        sources[eventName] = boost
        totalMulti += boost
    end

    return totalMulti, sources
end

function PlayerClass.HasVIP(self: Class): boolean
    return Utils:DoesPlayerHaveVIP(self.Player, self:GetProducts())
end

function PlayerClass.HasRobloxPlus(self: Class): boolean
    return self.Player.HasRobloxSubscription
end

-- // Session buffs | Luck, Discount and etc.
function PlayerClass.GetSessionBoostResolvers(self: Class): { [string]: () -> any? }
    return {
        BannerLuckBoost = self.GetBannerLuckBoost,
        BannerDiscount = self.GetBannerDiscount,
        GameShinyBoost = self.GetGameShinyBoost,
        BannerShinyBoost = self.GetBannerShinyBoost,
        AFKChamberBoost = self.GetAFKChamberBoost
    }
end

function PlayerClass.ProcessBoostSources(
    self: Class,
    sources: { [string]: number }
): { Total: number, Sources: { [string]: number } }
    local totalMulti = 0
    local totalSources = {}

    for _, nestedSources in sources do
        for sourceName, multi in nestedSources do
            if multi <= 0 then
                continue
            end
            totalMulti += multi
            totalSources[sourceName] = multi
        end
    end

    return {
        Total = totalMulti,
        Sources = totalSources
    }
end

function PlayerClass.GetBannerLuckBoost(self: Class, getSources: boolean?)
    local toProcess = {}

    local _, potionsSources = self:GetTotalPotionsMulti("BannerLuck")
    table.insert(toProcess, potionsSources)

    local result = self:ProcessBoostSources(toProcess)
    return getSources and result or result.Total
end

function PlayerClass.GetAFKChamberBoost(self: Class, getSources: boolean?)
    local toProcess = {}

    local _, productsSources = self:GetProductsTotalMulti("AFKChamberBoost")
    table.insert(toProcess, productsSources)

    local result = self:ProcessBoostSources(toProcess)
    return getSources and result or result.Total
end

function PlayerClass.GetBannerDiscount(self: Class, getSources: boolean?)
    local toProcess = {}

    local _, productsSources = self:GetProductsTotalMulti("BannerDiscount")
    table.insert(toProcess, productsSources)

    local result = self:ProcessBoostSources(toProcess)
    return getSources and result or result.Total
end

function PlayerClass.GetGameShinyBoost(self: Class, getSources: boolean?)
    local toProcess = {}

    local _, productsSources = self:GetProductsTotalMulti("GameShinyChanceBoost")
    table.insert(toProcess, productsSources)

    local _, eventSources = self:GetEventsTotalMulti("GameShinyChanceBoost")
    table.insert(toProcess, eventSources)

    local result = self:ProcessBoostSources(toProcess)
    return getSources and result or result.Total
end

function PlayerClass.GetBannerShinyBoost(self: Class, getSources: boolean?, assetRarity: string?)
    local toProcess = {}

    local _, productsSources = self:GetProductsTotalMulti("BannerShinyChanceBoost")
    table.insert(toProcess, productsSources)

    local _, eventSources = self:GetEventsTotalMulti("BannerShinyChanceBoost")

    -- Event Boosts only affect Mythic or higher rarities
    local rarityIndex = table.find(Information.OrderedRarities, assetRarity)
    local minimumIndex = table.find(Information.OrderedRarities, Information.BannerInfo.BannerShinyEventMinimumRarity)

    if not rarityIndex or rarityIndex >= minimumIndex then
        table.insert(toProcess, eventSources)
    end

    local result = self:ProcessBoostSources(toProcess)
    return getSources and result or result.Total
end

function PlayerClass.UpdateSessionBoosts(self: Class)
    if not self:SessionGet({ "SessionBoosts" }) then
        self:SessionSet({ "SessionBoosts" }, {})
    end

    local resolvers = self:GetSessionBoostResolvers()
    local valuesToSet = {}

    for key, resolver in resolvers do
        local result = resolver(self, true)
        valuesToSet[key] = result
    end

    self:SessionSetValues({ "SessionBoosts" }, valuesToSet)
    -- print(self:SessionGet({"SessionBoosts"}))
end

-- // Prompts
function PlayerClass.PromptTutorial(self: Class, pages: Types.TutorialPages)
    local promptId = self:GenerateID()
    local tutorialName

    for tutorial, tutorialPages in Information.Tutorials do
        if tutorialPages == pages then
            tutorialName = tutorial
        end
    end

    Nodes.PROMPT_TUTORIAL:FireClient(self.Player, pages, promptId)

    -- When tutorial prompt is closed by player, mark as completed
    if tutorialName then
        self.Maid[promptId] = Nodes.PROMPT_CLOSED:Connect(function(player: Player, closedId: number)
            if player ~= self.Player then
                return
            end
            if closedId ~= promptId then
                return
            end

            self:RawSet({ "CompletedTutorials", tutorialName }, true)
            self.Maid[promptId] = nil
        end)
    end

    return function()
        Nodes.PROMPT_CLOSE:FireClient(self.Player, promptId)
    end
end

function PlayerClass.IsTutorialCompleted(self: Class, pages: Types.TutorialPages)
    local tutorialName

    for tutorial, tutorialPages in Information.Tutorials do
        if tutorialPages == pages then
            tutorialName = tutorial
        end
    end

    if tutorialName then
        return self:Get({ "CompletedTutorials", tutorialName })
    end
    return false
end

function PlayerClass.PromptDialogue(self: Class, dialogue: Types.DialogueBlock)
    local promptId = self:GenerateID()

    Nodes.PROMPT_DIALOGUE:FireClient(self.Player, dialogue, promptId)

    return function()
        Nodes.PROMPT_CLOSE:FireClient(self.Player, promptId)
    end
end

function PlayerClass.PromptObtainedRewards(self: Class, rewards: { Types.RewardEntry }, isUnsorted: boolean?)
    local promptId = self:GenerateID()

    Nodes.PROMPT_OBTAINED_REWARDS:FireClient(self.Player, rewards, isUnsorted, promptId)

    return function()
        Nodes.PROMPT_CLOSE:FireClient(self.Player, promptId)
    end
end

function PlayerClass.PromptObtainedRewardSlots(self: Class, rewards: { Types.RewardEntry }, isUnsorted: boolean?)
    local promptId = self:GenerateID()

    Nodes.PROMPT_OBTAINED_REWARD_SLOTS:FireClient(self.Player, rewards, isUnsorted, promptId)

    return function()
        Nodes.PROMPT_CLOSE:FireClient(self.Player, promptId)
    end
end

function PlayerClass.PromptScreenTransition(self: Class, parameters: Types.ScreenTransitionParameters)
    local promptId = self:GenerateID()

    Nodes.PROMPT_SCREEN_TRANSITION:FireClient(self.Player, parameters, promptId)

    return function()
        if not self.Player or not self.Player.Parent then
            return
        end
        Nodes.PROMPT_CLOSE:FireClient(self.Player, promptId)
    end
end

function PlayerClass.CloseAllPrompts(self: Class)
    Nodes.PROMPT_CLOSE_ALL:FireClient(self.Player)
end

function PlayerClass.SendMessage(self: Class, message: string, properties: Types.MessageProperties?)
    Nodes.CLIENT_NOTIFICATION:FireClient(self.Player, Information.Messages.FormatMessage(message), properties)
end
function PlayerClass.SendDefault(self: Class, message: string, lifetime: number?)
    Nodes.CLIENT_MESSAGE:FireClient(self.Player, Information.Messages.FormatMessage(message), lifetime)
end
function PlayerClass.SendWarning(self: Class, message: string, lifetime: number?)
    Nodes.CLIENT_WARN:FireClient(self.Player, Information.Messages.FormatMessage(message), lifetime)
end
function PlayerClass.SendSuccess(self: Class, message: string, lifetime: number?)
    Nodes.CLIENT_SUCCESS:FireClient(self.Player, Information.Messages.FormatMessage(message), lifetime)
end
-- A unit speaking in the bottom-right corner (HUD.UnitDialogue). A new line replaces the
-- current one.
function PlayerClass.SendDialogue(self: Class, line: Types.UnitDialogueLine)
    Nodes.UNIT_DIALOGUE:FireClient(self.Player, {
        Unit = line.Unit,
        Text = Information.Messages.FormatMessage(line.Text),
        Mode = line.Mode,
        Lifetime = line.Lifetime,
        Ack = line.Ack,
        Placement = line.Placement
    })
end
function PlayerClass.ClearDialogue(self: Class)
    Nodes.UNIT_DIALOGUE:FireClient(self.Player, false)
end
function PlayerClass.SendItemNotification(self: Class, itemName: string, amount: number)
    Nodes.SEND_ITEM_NOTIFICATION:FireClient(self.Player, itemName, amount)
end

function PlayerClass.StartNavigation(self: Class, target: CFrame)
    Nodes.SET_PLAYER_NAVIGATION:FireClient(self.Player, target)
end

function PlayerClass.EndNavigation(self: Class)
    Nodes.CLEAR_PLAYER_NAVIGATION:FireClient(self.Player)
end

function PlayerClass.PlaySound(self: Class, sound: Sound, position: Vector3)
    Nodes.PLAY_SOUND:FireClient(self.Player, sound, position)
end

-- // Cutscenes
function PlayerClass.QueueCutscenes(
    self: Class,
    cutscenes: { { SceneId: string } },
    yield: boolean?,
    closeMenus: boolean?
)
    local toQueue = {}

    for _, queueInfo in cutscenes do
        if Nodes.HAS_CUTSCENE:InvokeSelf(queueInfo.SceneId) then
            table.insert(toQueue, queueInfo)
        end
    end

    -- Play cutscenes
    if #toQueue > 0 then
        local thread = coroutine.running()

        if closeMenus then
            Nodes.CLOSE_ALL_MENUS:FireClient(self.Player)
        end

        for index, cutsceneParams in toQueue do
            Nodes.QUEUE_CUTSCENE:FireSelf(
                self.Player,
                cutsceneParams.SceneId,
                TableUtils.Merge(cutsceneParams.Entry, {
                    OnFinished = function()
                        if yield and index == #toQueue then
                            pcall(task.spawn, thread)
                            pcall(coroutine.resume, thread)
                        end
                    end
                })
            )
        end
        if yield then
            coroutine.yield(thread)
        end
    end
end

function PlayerClass.QueueRewardCutscene(
    self: Class,
    rewardEntry: Types.RewardEntry,
    yield: boolean?,
    closeMenus: boolean?
)
    local assetData = rewardEntry.Data or {}
    local isShiny = assetData.Shiny or false
    local sceneIds = { `{rewardEntry.Asset}ObtainmentCutscene` }

    if isShiny then
        table.insert(sceneIds, 1, `{rewardEntry.Asset}ShinyObtainmentCutscene`)
    end

    for _, sceneId in sceneIds do
        if Nodes.HAS_CUTSCENE:InvokeSelf(sceneId) then
            self:QueueCutscenes({ { SceneId = sceneId, Entry = rewardEntry } }, yield, closeMenus)
            return
        end
    end
end

function PlayerClass.QueueRewardCutscenes(
    self: Class,
    rewards: { Types.RewardEntry },
    yield: boolean?,
    closeMenus: boolean?
)
    for _, rewardEntry in rewards do
        self:QueueRewardCutscene(rewardEntry, yield, closeMenus)
    end
end

function PlayerClass.IsCutscenePlaying(self: Class): boolean
    local cutsceneMap = Nodes.CUTSCENE_PLAYER_MAP:GetPlayerMap(self.Player) or {}
    local queue = cutsceneMap.Queue or {}
    return next(queue) ~= nil
end

-- // Levels
function PlayerClass.GetPlayerLevel(self: Class): number
    return self:Get({ "Level" })
end

function PlayerClass.AddPlayerExp(self: Class, amount: number)
    local oldExp = self:Get({ "Exp" }) or 0
    local newExp = Information.PlayerLevelInfo:ClampEXP(oldExp + amount)
    local newLevel = Information.PlayerLevelInfo:GetLevel(newExp)

    self:SetValues({}, {
        Level = newLevel,
        Exp = newExp
    })
end

function PlayerClass.SetPlayerExp(self: Class, amount: number)
    local newExp = Information.PlayerLevelInfo:ClampEXP(amount)
    local newLevel = Information.PlayerLevelInfo:GetLevel(newExp)

    self:SetValues({}, {
        Level = newLevel,
        Exp = newExp
    })
end

-- // Rewards
function PlayerClass.GetShinyRollSourceTypes(self: Class): {}
    return { "Banner", Enum.AnalyticsEconomyTransactionType.Gameplay, "LootBox", "EclipseEvent" }
end

function PlayerClass.AddReward(
    self: Class,
    assetName: string,
    amount: number?,
    assetData: { [any]: any }?,
    params: Types.RewardParameters?
): ({ string }, { { Types.AssetData } })
    assert(type(assetName) == "string" and #assetName > 0, "entry.Asset required")

    local params: Types.RewardParameters = params or {}
    local ignoreInventoryLimit = params.IgnoreInventoryLimit
    local source = params.Source
    local amount = amount or 1

    local assetInfo = Information:GetAsset(assetName)
    local assetIds, dataEntries = {}, {}

    assert(assetInfo, `No data found for {assetName}`)

    if not Utils:VerifyNumber(amount, 1, nil, true) then
        warn(`Invalid amount {amount}`)
        return assetIds, dataEntries
    end

    -- Unstackable assets return their asset id
    local isStackable = Information:IsAssetStackable(assetName)
    if not isStackable and amount > 1 then
        for index = 1, amount do
            local addedIds, addedData = self:AddReward(assetName, 1, assetData, params)
            TableUtils.MutExtend(assetIds, addedIds)
            TableUtils.MutExtend(dataEntries, addedData)
        end
    else
        if assetInfo.Type == "Unit" then
            local assetData = assetData or {}
            assetData.ForceLocked = params.ForceLocked

            -- Roll Shiny
            local shinySourceTypes = self:GetShinyRollSourceTypes()
            local shouldRollShiny = params.RollShiny
                or (
                    not params.ShinyDisabled
                    and assetData.Shiny == nil
                    and (source and source.SourceType and table.find(shinySourceTypes, source.SourceType))
                )

            if shouldRollShiny then
                local baseChance = Information.BannerInfo.BaseShinyChance / 100
                local boost = self:GetGameShinyBoost()
                local roll = random:NextNumber()
                local boostedChance = baseChance * (1 + boost)
                assetData.Shiny = roll <= boostedChance
            end

            local assetId, assetData = self:AddUnit(assetName, assetData, ignoreInventoryLimit)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Equipment" then
            local assetData = assetData or {}
            local quality = assetData.Quality

            local assetId, assetData = self:AddEquipment(assetName, quality, assetData, ignoreInventoryLimit)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Skin" then
            local assetId, assetData = self:AddSkin(assetName, assetData, ignoreInventoryLimit)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Payload" then
            local assetId, assetData = self:AddPayload(assetName, assetData, ignoreInventoryLimit)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Accessory" then
            local assetId, assetData = self:AddAccessory(assetName, assetData, ignoreInventoryLimit)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Mount" then
            local assetId, assetData = self:AddMount(assetName, assetData)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Title" then
            local assetId, assetData = self:AddTitle(assetName, assetData)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Portal" then
            local assetId, assetData = self:AddPortal(assetName, assetData)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif assetInfo.Type == "Product" then
            Nodes.REWARD_STORE_PRODUCT:FireSelf(self.Player, assetName, {})
            table.insert(assetIds, assetName)
            table.insert(dataEntries, {
                Asset = assetName
            })
        elseif assetInfo.Type == "FishingRod" then
            local assetId, assetData = self:AddFishingRod(assetName, assetData)
            table.insert(assetIds, assetId)
            table.insert(dataEntries, assetData)
        elseif not assetInfo.Unobtainable then
            local amountToAdd = self:AddStackableAsset(assetName, amount, ignoreInventoryLimit, source) or 0
            if amountToAdd > 0 then
                if assetInfo.SubType == "Lootbox" and assetInfo.InstantRedemption then
                    local addedIds, addedData = self:OpenLootbox(assetName, amountToAdd, true, true)
                    TableUtils.MutExtend(assetIds, addedIds)
                    TableUtils.MutExtend(dataEntries, addedData)
                else
                    table.insert(assetIds, assetName)
                    table.insert(dataEntries, {
                        Asset = assetName,
                        Amount = amountToAdd
                    })
                end
            end
        end
    end
    -- Recursive unstackable grants are recorded by their leaf call only.
    if self.SessionRewardTracker and not isStackable and amount <= 1 and assetInfo.Type ~= "Product" then
        self.SessionRewardTracker:AddEntries(dataEntries)
    end
    if #dataEntries > 0 then
        self:RefreshQuestStateObjective("OwnAsset")
    end
    return assetIds, dataEntries
end

-- Returns whether or not the passed reward entry should drop, taking into account chance
-- and pity
function PlayerClass.RollRewardDrop(self: Class, entry: Types.RewardEntry, stageInfo: {}?): boolean?
    local assetName = entry.Asset
    local chance = entry.Chance
    local pity = entry.Pity
    local isOneTimePity = entry.OneTimePity

    -- Pity
    if pity and stageInfo then
        local currentPityData = self:GetPityData(entry)
        local currentPity = currentPityData.Pity or 0
        local isClaimable = if isOneTimePity then not currentPityData.Claimed else true

        if currentPity + 1 >= pity and isClaimable then
            chance = 100
        end

        if isClaimable then
            local pityMultiplier = Information.Portals:GetAugmentPityMultiplier(stageInfo.Augment)
            local newPity = math.min(currentPity + pityMultiplier, pity)
            self:SetPity(entry, newPity)
        end
    end

    -- Drop chance
    if chance then
        local currentPityData = self:GetPityData(entry)
        local chanceMultiplier = (entry.ChanceMultiplier or 100) / 100
        chance *= chanceMultiplier

        local threshold = math.clamp(chance, 0, 100) / 100
        local isDrop = random:NextNumber() <= threshold

        if not isDrop then
            return
        end

        if pity and stageInfo then
            self:SetPity(entry, 0)
            self:SetPityClaimed(entry, true)
        end
    end

    return true
end

-- Returns the passed reward entry's drop amount
function PlayerClass.RollRewardAmount(self: Class, entry: Types.RewardEntry): number?
    local amount = entry.Amount or 1
    if type(amount) == "table" then
        local min = math.min(amount[1], amount[2])
        local max = math.max(amount[1], amount[2])
        local range = math.abs(max - min)
        amount = min + range * random:NextNumber()
    end
    -- if entry.AmountMultiplier then amount = math.max(1, math.floor(amount *
    -- (entry.AmountMultiplier / 100))) end
    return amount
end

-- Tries to roll the passed reward entry, returning an edited entry with no rng values
-- when rolled successfully.
function PlayerClass.RollRewardEntry(self: Class, entry: Types.RewardEntry, stageInfo: {}?): Types.RewardEntry?
    assert(entry and typeof(entry) == "table", "missing/invalid entry")
    local assetName = entry.Asset
    local assetInfo = Information:GetAsset(assetName)
    if not assetInfo then
        warn(`Invalid reward {assetName}!`)
        self:SendWarning("An invalid reward was found! Please report this to the developers.")
        return
    end

    local isDropped = self:RollRewardDrop(entry, stageInfo)
    if isDropped then
        local rolledEntry = TableUtils.Copy(entry, true)
        local rewardAmount = self:RollRewardAmount(entry)
        rolledEntry.Pity = nil
        rolledEntry.Chance = nil
        rolledEntry.Amount = rewardAmount
        return rolledEntry
    end
end

-- Rolls the specified reward entry using the Chance parameter
function PlayerClass.TryRewardEntry(
    self: Class,
    entry: Types.RewardEntry,
    stageInfo: {}?,
    source: Types.RewardSource
): ({ Types.AssetID }, { Types.AssetData })
    assert(entry and typeof(entry) == "table", "missing/invalid entry")
    local assetName = entry.Asset
    local assetInfo = Information:GetAsset(assetName)
    assert(assetInfo, `No data found for {assetName}`)

    local rolledEntry = self:RollRewardEntry(entry, stageInfo)
    if rolledEntry then
        local assetName = rolledEntry.Asset
        local rewardAmount = rolledEntry.Amount
        local assetData = rolledEntry.Data
        local isShinyDisabled = rolledEntry.ShinyDisabled
        local rollShiny = rolledEntry.RollShiny
        local forceLocked = rolledEntry.ForceLocked

        local addedIds, addedEntries = self:AddReward(assetName, rewardAmount, assetData, {
            Source = source,
            ShinyDisabled = isShinyDisabled,
            RollShiny = rollShiny,
            ForceLocked = forceLocked
        })

        local rewardEntries = {}
        for _, assetData in addedEntries do
            table.insert(
                rewardEntries,
                TableUtils.Merge(rolledEntry, { Asset = assetData.Asset, Data = assetData, Amount = assetData.Amount })
            )
        end
        return addedIds, addedEntries, rewardEntries
    end
    return {}, {}, {}
end

-- Rolls the specified reward entries using the Chance parameter
function PlayerClass.TryRewardEntries(
    self: Class,
    entries: { Types.RewardEntry },
    stageInfo: {}?,
    merge: boolean?,
    display: boolean?,
    source: Types.RewardSource?
): ({ string }, { Types.AssetData }, { Types.RewardEntry })
    if typeof(entries) ~= "table" then
        return
    end

    local mergedEntries = merge and Information:MergeRewardEntries(entries) or entries
    local assetIds, dataEntries, rewardEntries = {}, {}, {}

    for _, entry in mergedEntries do
        local addedIds, addedDataEntries, addedRewardEntries = self:TryRewardEntry(entry, stageInfo, source)
        TableUtils.MutExtend(assetIds, addedIds)
        TableUtils.MutExtend(dataEntries, addedDataEntries)
        TableUtils.MutExtend(rewardEntries, addedRewardEntries)
    end
    if display and #dataEntries > 0 then
        self:PromptObtainedRewardSlots(rewardEntries)
    end
    return assetIds, dataEntries, rewardEntries
end

-- Gives the specified reward entry guaranteed, ignoring the Chance parameter
function PlayerClass.AddRewardEntry(
    self: Class,
    entry: Types.RewardEntry,
    ignoreInventoryLimit: boolean?,
    source: Types.RewardSource?
): ({ string }, { Types.AssetData })
    assert(entry and typeof(entry) == "table", "missing/invalid entry")
    local assetName = entry.Asset
    local assetInfo = Information:GetAsset(assetName)
    assert(assetInfo, `No data found for {assetName}`)

    local rewardAmount = self:RollRewardAmount(entry)
    local assetIds, dataEntries = self:AddReward(assetName, rewardAmount, entry.Data, {
        IgnoreInventoryLimit = ignoreInventoryLimit,
        Source = source
    })
    local rewardEntries = {}

    for _, assetData in dataEntries do
        local addedEntry = TableUtils.Copy(entry, true)
        addedEntry.Asset = assetData.Asset
        addedEntry.Pity = nil
        addedEntry.Chance = nil
        addedEntry.Amount = assetData.Amount or rewardAmount
        addedEntry.Data = assetData
        table.insert(rewardEntries, addedEntry)
    end
    return assetIds, dataEntries, rewardEntries
end

function PlayerClass.AddRewardEntries(
    self: Class,
    entries: { Types.RewardEntry },
    merge: boolean?,
    display: boolean?,
    ignoreInventoryLimit: boolean?,
    source: Types.RewardSource?
): { Types.RewardEntry? }
    if typeof(entries) ~= "table" then
        return
    end

    local mergedEntries = merge and Information:MergeRewardEntries(entries) or entries
    local assetIds, dataEntries, rewardEntries = {}, {}, {}

    for _, entry in mergedEntries do
        local addedIds, addedDataEntries, addedRewardEntries = self:AddRewardEntry(entry, ignoreInventoryLimit, source)
        TableUtils.MutExtend(assetIds, addedIds)
        TableUtils.MutExtend(dataEntries, addedDataEntries)
        TableUtils.MutExtend(rewardEntries, addedRewardEntries)
    end
    if display and next(rewardEntries) then
        self:PromptObtainedRewardSlots(rewardEntries)
    end
    return assetIds, dataEntries, rewardEntries
end

-- Returns whether or not the player can receive all of the passed reward entries
function PlayerClass.CanReceiveRewards(self: Class, rewardEntries: { Types.RewardEntry }): (boolean, string?)
    local assets = {}

    for _, rewardEntry in rewardEntries do
        if rewardEntry.IsSpecial then
            continue
        end
        if not self:CanReceiveAsset(rewardEntry.Asset, rewardEntry.Amount) then
            assets[rewardEntry.Asset] = true
        end
    end

    if next(assets) then
        local toConcat = {}

        for assetName in assets do
            local assetInfo = Information:GetAsset(assetName) or {}
            local displayName = assetInfo.DisplayName or assetName

            table.insert(toConcat, displayName)
        end
        return false, table.concat(toConcat, ", ")
    end
    return true
end

-- // Assets
function PlayerClass.GetAssetData(self: Class, assetType: string, assetId: string)
    local typeInfo = Information.AssetTypes[assetType] or {}
    local inventoryKey = typeInfo.DataKey or ""
    return self:Get({ inventoryKey, assetId })
end
function PlayerClass.GetAssetName(self: Class, assetType: string, assetId: string)
    local assetData = self:GetAssetData(assetType, assetId) or {}
    return assetData.Asset
end

function PlayerClass.AddStackableAsset(
    self: Class,
    assetName: string,
    amount: number?,
    ignoreInventoryLimit: number?,
    source: Types.RewardSource?
): boolean
    local assetType = Information:GetAssetType(assetName)
    local assetInfo = Information:GetAsset(assetName)
    local typeInfo = Information.AssetTypes[assetType]
    assert(typeInfo, `Unknown assetType {assetType} assetName {assetName}`)
    assert(typeInfo.Stackable, `Must be stackable asset type`)

    local amount = amount or 1
    local cappedAmount = self:GetCappedAssetAmount(assetName, amount)

    if cappedAmount <= 0 then
        local warningMsg = `{assetName} amount has reached the global cap. The asset was not given`
        self:SendWarning(warningMsg)
        warn(warningMsg)
        return
    end

    if not Utils:VerifyNumber(cappedAmount, 1, math.huge) then
        warn(`Amount value is invalid!`)
        return
    end

    if assetName == "UnitEXP" then
        self:AddExpToEquippedUnits(cappedAmount)
    elseif assetName == "PlayerEXP" then
        self:AddPlayerExp(cappedAmount)
    elseif assetInfo and assetInfo.SubType == "BattlepassEXP" then
        self:AddBattlepassEXP(assetName, amount)
    else
        cappedAmount = self:GetAssetReceivableAmount(assetName, cappedAmount, ignoreInventoryLimit)
        if cappedAmount <= 0 then
            return
        end

        if typeInfo.Stackable then
            if self:HasAsset(assetName) then
                local currentAmount = self:GetAssetAmount(assetName) or 0
                self:SetDeferred({ typeInfo.DataKey, assetName, "Amount" }, currentAmount + cappedAmount, 0.1)
            else
                self:SetDeferred({ typeInfo.DataKey, assetName }, { Amount = cappedAmount }, 0.1)
            end
        end

        self:IncrementQuestObjective("ObtainAsset", cappedAmount, {
            AssetName = assetName,
            AssetType = assetType,
            SourceType = (source and source.SourceType) or "Gameplay"
        })
        self:LogEconomyEvent(assetName, cappedAmount, source)
    end
    -- Track the accepted amount, including direct AddItem grants. Instant lootboxes are
    -- replaced by their contents, which record their own grants.
    if self.SessionRewardTracker and not (assetInfo.SubType == "Lootbox" and assetInfo.InstantRedemption) then
        self.SessionRewardTracker:Add({ Asset = assetName, Amount = cappedAmount })
    end
    return cappedAmount
end
function PlayerClass.RemoveAsset(
    self: Class,
    assetType: string,
    assetId: string,
    amount: number?,
    source: Types.RewardSource?
)
    if assetType == "Unit" then
        self:RemoveUnit(assetId)
    elseif assetType == "Skin" then
        self:RemoveSkin(assetId)
    elseif assetType == "Equipment" then
        self:RemoveEquipment(assetId)
    elseif assetType == "Item" then
        self:RemoveItem(assetId, amount, source)
    elseif assetType == "Title" then
        self:RemoveTitle(assetId, amount)
    elseif assetType == "Emote" then
        self:RemoveEmote(assetId, amount)
    elseif assetType == "Mount" then
        self:RemoveMount(assetId)
    elseif assetType == "Accessory" then
        self:RemoveAccessory(assetId)
    elseif assetType == "Portal" then
        self:RemovePortal(assetId)
    else
        warn(`unsupported assetType {assetType}`)
    end
end

function PlayerClass.FavoriteAsset(self: Class, assetType: string, assetId: string): boolean
    local typeInfo = Information.AssetTypes[assetType] or {}
    assert(typeInfo.FavoriteAllowed == true, `AssetType {assetType} not allowed to be favorited`)

    local inventoryKey = typeInfo.DataKey
    local isFavorited = self:Get({ inventoryKey, assetId, "Favorited" })

    if isFavorited then
        self:Set({ inventoryKey, assetId, "Favorited" }, nil)
    else
        self:Set({ inventoryKey, assetId, "Favorited" }, os.time())
    end
    return true
end
function PlayerClass.LockAsset(self: Class, assetType: string, assetId: string): boolean
    local typeInfo = Information.AssetTypes[assetType] or {}
    assert(typeInfo.LockAllowed == true, `AssetType {assetType} not allowed to be locked`)

    local inventoryKey = typeInfo.DataKey
    local isLocked = self:Get({ inventoryKey, assetId, "Locked" })

    if isLocked then
        self:Set({ inventoryKey, assetId, "Locked" }, nil)
    else
        self:Set({ inventoryKey, assetId, "Locked" }, true)
    end
    return true
end
function PlayerClass.SellAsset(self: Class, assetType: string, assetId: string): boolean
    local assetName = self:GetAssetName(assetType, assetId)
    assert(assetName, `unknown assetType {assetType} assetId {assetId}`)

    local assetData = self:GetAssetData(assetType, assetId)
    if not Information:CanSellAsset(assetData) then
        return
    end

    local source: Types.RewardSource = { SourceType = "SellAsset" }
    local sellRewards = Information:GetAssetSellRewards(assetName, assetData)
    assert(next(sellRewards) ~= nil, `AssetType {assetType} assetId {assetId} unable to be sold`)
    self:AddRewardEntries(sellRewards, nil, nil, nil, source)
    self:RemoveAsset(assetType, assetId)
    self:IncrementSoldAssets(assetType)

    return true
end
function PlayerClass.SellAssets(self: Class, assetType: string, assetIds: { [string]: true }): boolean
    assert(typeof(assetIds) == "table", `unknown assetIds {assetIds}`)

    local maxBulkSellAssets = 500
    local requestedCount = 0
    for _ in assetIds do
        requestedCount += 1
    end

    local rewards = {}
    local source: Types.RewardSource = { SourceType = "SellAsset" }

    local counter = 0
    for assetId in assetIds do
        if counter >= maxBulkSellAssets then
            break
        end

        local assetData = self:GetAssetData(assetType, assetId)
        if not assetData or assetData.Locked or assetData.ForceLocked then
            continue
        end

        local sellRewards = Information:GetAssetSellRewards(assetData.Asset, assetData)
        if not sellRewards or #sellRewards <= 0 then
            continue
        end

        self:RemoveAsset(assetType, assetId)
        counter += 1
        for _, reward in sellRewards do
            table.insert(rewards, reward)
        end
    end

    if #rewards > 0 then
        self:AddRewardEntries(rewards, nil, nil, nil, source)
        self:IncrementSoldAssets(assetType, counter)
    end

    if requestedCount > maxBulkSellAssets then
        self:SendWarning(`Can't sell this many items at once, sold {counter} of {requestedCount}`)
    end

    return true
end

function PlayerClass.IncrementSoldAssets(self: Class, assetType: string, amount: number?)
    local amount = amount or 1
    if not assetType then
        return
    end

    local key = `{assetType}Sold`
    local soldAmount = self:Get({ key })
    if not soldAmount or not Utils:VerifyNumber(soldAmount) then
        soldAmount = 0
    end

    self:Set({ key }, soldAmount + amount)
end

-- // Units
function PlayerClass.GetPlayerUnitData(self: Class): Types.PlayerUnitData
    return self.Replica.Data.UnitData
end

function PlayerClass.GetUnitData(self: Class, unitId: Types.UnitID): Types.UnitData?
    return self.Replica.Data.UnitData[unitId]
end

function PlayerClass.GetUnitInfo(self: Class, unitId: Types.UnitID): Types.UnitInfo?
    local unitName = self:GetUnitName(unitId)
    return Information.Units[unitName]
end

function PlayerClass.GetUnitName(self: Class, unitId: Types.UnitID): Types.UnitName?
    local unitData = self:GetUnitData(unitId)
    return unitData and unitData.Asset
end

function PlayerClass.GetUnitDisplayName(self: Class, unitId: Types.UnitID): Types.UnitInfo?
    local unitInfo = self:GetUnitInfo(unitId) or {}
    return unitInfo.DisplayName or self:GetUnitName(unitId)
end

function PlayerClass.GetUnitEquippedSkinData(self: Class, unitId: Types.UnitID): {}?
    local unitData = self:GetUnitData(unitId) or {}
    local skinData = self:GetSkinData(unitData.Skin)
    return skinData
end

function PlayerClass.GetUnitEquippedAccessoryData(self: Class, unitId: Types.UnitID): {}?
    local unitData = self:GetUnitData(unitId) or {}
    local accessoryData = self:GetAccessoryData(unitData.Accessory)
    return accessoryData
end

function PlayerClass.GetUnitTakedowns(self: Class, unitId: string)
    local unitData = self:GetUnitData(unitId)
    if unitData then
        return unitData.TotalTakedowns or 0
    end
    return 0
end

function PlayerClass.GetUnitWorthiness(self: Class, unitId: string)
    local unitData = self:GetUnitData(unitId)
    if unitData then
        return unitData.Worthiness or 0
    end
    return 0
end

function PlayerClass.GetUnitExpMultiplier(self: Class, unitId: string): number?
    local unitData = self:GetUnitData(unitId)
    local multiplier = 1

    local trait = unitData.Trait
    if trait then
        local traitInfo = Information.Traits.TraitData[trait]
        local expMultiplier = traitInfo and traitInfo.ExpIncrease or 0
        multiplier += expMultiplier
    end

    return multiplier
end

function PlayerClass.AddUnit(self: Class, unitName: Types.UnitName, extraData: {}?): (Types.UnitID, Types.UnitData)
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local unitId = Information:GenerateAssetId(unitName)
    assert(unitId, `ID was not generated for {self.Name}`)

    local originalOwnerID = self.Player.UserId
    local newUnitData = Information:GetDefaultUnitData(unitName)
    newUnitData.OriginalOwner = originalOwnerID

    if typeof(extraData) == "table" then
        for key, value in extraData do
            if key == "Shiny" and value == false then
                value = nil
            end
            newUnitData[key] = value
        end
    end

    self:Set({ "UnitData", unitId }, newUnitData)
    self:AddToIndex("Unit", unitName, newUnitData)

    if Information.Quests:GetQuestInfo("Unit", unitName) then
        Nodes.QUEST_ADD:InvokeSelf(self.Player, "Unit", unitName, `Received new unit quest!`)
    end

    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = unitName,
        AssetType = "Unit",
        AssetRarity = unitInfo.Rarity,
        Shiny = newUnitData.Shiny
    })

    return unitId, newUnitData
end

function PlayerClass.RemoveUnit(self: Class, unitId: Types.UnitID): Types.UnitID
    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local equippedSlotIndex = self:FindHotbarIndex(unitId)
    if equippedSlotIndex then
        self:UnequipUnit(unitId)
    end
    if self:IsUnitInTrainingGrounds(unitId) then
        self:RemoveUnitTrainingGrounds(unitId)
    end

    self.UnitRemoved:Fire(unitId)
    self:UnequipAllEquipment(unitId)
    self:UnequipUnitSkinFromUnitID(unitId)
    self:UnequipUnitAccessoryFromUnitID(unitId)
    self:RemoveShowcaseUnit(unitId)
    self:Set({ "UnitData", unitId }, nil)
    Nodes.COSMETIC_UNEQUIP_UNIT:FireSelf(self.Player, unitId)

    return unitId
end

function PlayerClass.UpdateUnitModel(self: Class, unitId: Types.UnitID)
    local slotIndex = self:FindHotbarIndex(unitId)
    if not slotIndex then
        return
    end

    if not self:ShouldShowUnitFollower(slotIndex) then
        return
    end

    Nodes.UNIT_UPDATE_FOR_PLAYER:FireAllClients(self.Player, unitId, {
        Rebuild = true,
        UnitData = self:GetUnitData(unitId),
        SkinData = self:GetUnitEquippedSkinData(unitId) or {},
        AccessoryData = self:GetUnitEquippedAccessoryData(unitId),
        HotbarSlot = slotIndex
    })
end

function PlayerClass.IsStatGradeFiltered(self: Class, statName: string, statGrade: string): boolean
    local isFiltered = self:Get({ "Settings", "StatFiltering", statName, statGrade })
    if isFiltered == nil then
        local defaultGrades = Information.Settings.Default.StatFiltering[statName] or {}
        isFiltered = defaultGrades[statGrade]
    end
    return isFiltered
end

function PlayerClass.RollPotentials(self: Class, unitId: Types.UnitID, locked: { string }, isSkipping: boolean?)
    if not self:IsUnitManagementAllowed() then
        return
    end

    if not self:Debounce("RollStat", Information.StatPotential.RerollDebounce) then
        -- Allow skipping to bypass filter cooldown, only if regular reroll cd has
        -- elapsed.
        if not isSkipping or self:GetDebounceElapsed("RollStat") < Information.StatPotential.RerollDebounce then
            return
        end
    end

    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)
    assert(typeof(locked) == "table", `Invalid locked {locked}`)

    local unitInfo = Information:GetAsset(unitData.Asset)
    if not unitInfo then
        return
    end
    if unitInfo.BlockRerolls == true then
        self:SendWarning("This unit cannot reroll traits or stats!")
        return
    end

    local locksUsed = Utils:GetDictLength(locked)
    assert(
        self:HasSufficientAsset(Information.StatPotential.LockItem, locksUsed),
        `Player {self.Player.Name} does not have enough stat locks`
    )
    assert(
        self:HasSufficientAsset(Information.StatPotential.RerollItem, 1),
        `Player {self.Player.Name} does not have enough stat rerolls`
    )

    -- Since we allow client to spam queue reroll events, make sure queued events don't
    -- accidentally roll past filtered stat grades
    local potentials = unitData.StatPotential
    for stat, potentialData in potentials do
        if locked[stat] then
            continue
        end
        if self:IsStatGradeFiltered(stat, potentialData.Potential) and not isSkipping then
            return
        end
    end

    local worthiness = unitData.Worthiness or 0
    local worthinessPerRoll = Information.StatPotential.WorthinessPerRoll
    local newWorthiness = math.max(0, worthiness - worthinessPerRoll)

    local statRollAmount = unitData.StatRollAmount or 0
    local minStat = Information.StatPotential:GetWorthinessMinStat(worthiness)
    local lowestOrder = math.huge
    local rolledStatCount = 0
    local highestGradeOrder = 0

    for _, stat in { "Damage", "Range", "SPA" } do
        if locked[stat] then
            continue
        end

        local potentialData = Information.StatPotential:RollStatPotential(minStat)
        local gradeOrder = Information.StatPotential:GetGradeOrder(potentialData.Potential)
        rolledStatCount += 1

        potentials[stat] = potentialData
        lowestOrder = math.min(lowestOrder, gradeOrder)
        highestGradeOrder = math.max(highestGradeOrder, gradeOrder)
        if self:IsStatGradeFiltered(potentialData.Potential) then
            self:SetDebounce("RollStat", 2)
        end
    end

    if locksUsed > 0 then
        self:RemoveItem("StatLock", locksUsed)
    end
    self:RemoveItem("StatReroll", 1)

    self:SetValues({ "UnitData", unitId }, {
        Worthiness = newWorthiness,
        StatPotential = potentials,
        StatRollAmount = statRollAmount + 1
    })

    -- Quest Objective
    local context = {
        AssetName = unitData.Asset,
        Locked = locksUsed > 0,
        GradeOrder = lowestOrder,
        RolledStatCount = rolledStatCount,
        StatRollAmount = statRollAmount + 1,
        HighestGradeOrder = highestGradeOrder
    }
    self:IncrementQuestObjective("RollStat", 1, context)
    self:TryAddBadges(context)

    return potentials
end

function PlayerClass.NormalizeShinyUnits(self: Class, unitIds: { Types.UnitID })
    if not self:IsUnitManagementAllowed() then
        return
    end

    local normalizeRewards = Information.ShinyNormalizeRewards
    local totalRewards = {}

    for _, unitId in unitIds do
        local unitData = self:GetUnitData(unitId)
        if not unitData then
            continue
        end
        if not unitData.Shiny then
            continue
        end

        local unitInfo = Information:GetAsset(unitData.Asset)
        if not unitInfo then
            continue
        end

        local reward = normalizeRewards[unitInfo.Rarity]
        if not reward then
            continue
        end

        self:Set({ "UnitData", unitId, "Shiny" }, nil)
        self:UpdateUnitModel(unitId)
        self:AddToIndex("Unit", unitData.Asset)
        table.insert(totalRewards, reward)
    end

    if #totalRewards > 0 then
        self:AddRewardEntries(totalRewards, true)
        self:PromptObtainedRewardSlots(totalRewards)
    end
    return true
end

function PlayerClass.TransferShiny(self: Class, unitId: Types.UnitID, unitId2: Types.UnitID)
    if not self:IsUnitManagementAllowed() then
        return
    end

    local unitData, unitData2 = self:GetUnitData(unitId), self:GetUnitData(unitId2)
    assert(unitData, `Unit {unitId} not found in player's data!`)
    assert(unitData2, `Unit {unitId2} not found in player's data!`)
    assert(unitData.Shiny and not unitData2.Shiny, `Shiny Transfer conditions are not met to convert!`)

    if unitData.Locked then
        self:SendWarning("You can't transfer from a locked unit!")
        return
    end

    local unit1Name = unitData.Asset
    local unit2Name = unitData2.Asset
    local isValidUnits = unit1Name == unit2Name or Information.Evolutions:CanTransferShiny(unit1Name, unit2Name)
    assert(isValidUnits, `Unit {unitId} does not match unit {unitId2}!`)

    local success = self:TryRemoveItem("Gold", Information.ShinyTransferCost, { SourceType = "ShinyTransfer" })
    if not success then
        return
    end

    local trait1, trait2 = unitData.Trait, unitData2.Trait
    local traitInfo1, traitInfo2 =
        trait1 and Information.Traits.TraitData[trait1], trait2 and Information.Traits.TraitData[trait2]
    local transferredTrait = trait1
    if traitInfo2 and (not traitInfo1 or (traitInfo1.Chance > traitInfo2.Chance)) then
        transferredTrait = trait2
    end

    self:RemoveUnit(unitId)
    self:Set({ "UnitData", unitId2, "Trait" }, transferredTrait)
    self:Set({ "UnitData", unitId2, "Shiny" }, true)
    self:AddToIndex("Unit", unit2Name, { Shiny = true })

    self:UpdateUnitModel(unitId2)

    return true
end

function PlayerClass.TransferStats(
    self: Class,
    unitId: Types.UnitID,
    unitId2: Types.UnitID,
    selectedStats: { [string]: true }
)
    if not self:IsUnitManagementAllowed() then
        return
    end

    assert(
        selectedStats and typeof(selectedStats) == "table",
        `Selected stats must be a table with selected stats! {selectedStats}`
    )

    local transferCount = Utils:GetDictLength(selectedStats)
    assert(Utils:VerifyNumber(transferCount, 1, 3), `Invalid transferCount {transferCount}`)

    local unitData, unitData2 = self:GetUnitData(unitId), self:GetUnitData(unitId2)
    assert(unitData, `Unit {unitId} not found in player's data!`)
    assert(unitData2, `Unit {unitId2} not found in player's data!`)

    if unitData.Locked then
        self:SendWarning("You can't transfer from a locked unit!")
        return
    end

    if unitId == unitId2 then
        self:SendWarning("You can't transfer from the same unit!")
        return
    end

    local unitInfo, unitInfo2 = Information:GetAsset(unitData.Asset), Information:GetAsset(unitData2.Asset)
    local isAllowed =
        Information.StatPotential:IsTransferAllowed(Information.OrderedRarities, unitInfo.Rarity, unitInfo2.Rarity)
    assert(isAllowed, `Stat transfer not allowed!`)

    local transferCost = Information.StatPotential:GetTransferCost(unitData, unitData2, selectedStats)
    local source = { SourceType = "StatTransfer" }
    local success = self:TryRemoveItem("Gold", transferCost, source)
    if not success then
        return
    end

    local unitDataCopy = TableUtils.Copy(unitData, true)
    local unitData2Copy = TableUtils.Copy(unitData2, true)

    for stat in selectedStats do
        unitData2Copy.StatPotential[stat] = unitData.StatPotential[stat]
    end
    self:Set({ "UnitData", unitId2 }, unitData2Copy)

    unitDataCopy.Level = 1
    unitDataCopy.EXP = 0
    unitDataCopy.Trait = nil
    unitDataCopy.SubTrait = nil
    unitDataCopy.StatPotential = Information.StatPotential:RollAllPotentials(nil, 12)
    self:Set({ "UnitData", unitId }, unitDataCopy)
    self:SendSuccess("Stat Potentials successfully transferred!")

    self:IncrementQuestObjective("TransferStat", transferCount, {
        Asset = unitDataCopy.Asset
    })

    return true
end

-- function PlayerClass.FuseUnits(self: Class, unitId: Types.UnitID, units: { Types.UnitID
-- }) assert(units and typeof(units) == "table" and #units > 0,
-- `Must provide units to fuse with!`)

--  local unitData = self:GetUnitData(unitId) assert(unitData,
--  `Unit {unitId} not found in player's data!`)

--  local totalExp = 0 for _, uId in units do local uData = self:GetUnitData(uId) if not
--  uData then continue end local uInfo = Information:GetAsset(uData.Asset) local rarity =
--  uInfo and uInfo.Rarity totalExp += (rarity and
--  Information.Fusing.EXP_PER_RARITY[rarity] or 0) self:RemoveUnit(uId) end

--  self:AddUnitExp(unitId, totalExp)
--  self:SendSuccess(`Successfully fused {#units} units for {FusionUtils.formatNumber(totalExp)} EXP!`)
--  return totalExp end

function PlayerClass.SwapUnitTrait(self: Class, unitId: Types.UnitID): boolean?
    if not self:Debounce("SwapUnitTrait", 1) then
        self:SendWarning("Please wait before doing that again!")
        return
    end

    if not self:IsUnitManagementAllowed() then
        self:SendWarning("Not allowed to swap trait right now!")
        return
    end

    local unitData = self:GetUnitData(unitId)
    if not unitData then
        return
    end

    local mainTrait = unitData.Trait
    local subTrait = unitData.SubTrait

    self:ReconcileSet({ "UnitData", unitId, "Trait" }, subTrait)
    self:ReconcileSet({ "UnitData", unitId, "SubTrait" }, mainTrait)
    self:SendSuccess("Swapped trait slots!")
    return true
end

function PlayerClass.AscendUnit(self: Class, unitId: Types.UnitID, dupeUnitIds: { [Types.UnitID]: true })
    if not self:IsUnitManagementAllowed() then
        return
    end

    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    if unitInfo.Rarity ~= "Mythic" then
        return
    end
    if unitInfo.AscensionDisabled then
        return
    end

    for dupeUnitId in dupeUnitIds do
        local dupeData = self:GetUnitData(dupeUnitId)
        assert(dupeData, `Unit {unitId} not found in player's data!`)

        local dupeName = dupeData.Asset
        local isValidUnits = Information.Ascensions:CanUseSacrifice(unitName, dupeName)
        assert(isValidUnits, `Unit {unitId} does not match unit {dupeUnitId}!`)
    end

    local currentAscension = unitData.Ascension or 0
    local dupeCount = TableUtils.Count(dupeUnitIds)
    if currentAscension + dupeCount > Information.Ascensions.MaxLevel then
        warn(`Tried to ascend unit over limit`)
        return
    end

    local recipe = Information.Ascensions:GetAscensionRecipe(unitName, currentAscension, dupeCount)
    assert(recipe, `Unit does not have an ascension recipe {unitName}`)

    local hasRecipe = self:HasRecipe(recipe)
    if not hasRecipe then
        self:SendWarning("You don't have all of the required items!")
        return
    end

    local source = { SourceType = "Ascension" }
    local success = self:TryRemoveRequirements(recipe.Requirements, nil, source)
    if not success then
        return
    end

    for dupeUnitId in dupeUnitIds do
        self:RemoveUnit(dupeUnitId)
    end

    self:Set({ "UnitData", unitId, "Ascension" }, currentAscension + dupeCount)
    self:SendSuccess(`Successfully ascended unit!`)
    return true
end

function PlayerClass.UnequipAllEquipment(self: Class, unitId: Types.UnitID)
    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local unitEquipment = unitData.Equipment or {}
    for _, equipmentId in unitEquipment do
        Nodes.EQUIPMENT_UNEQUIP:InvokeSelf(self.Player, equipmentId)
    end
end

function PlayerClass.AddTakedownsToUnit(self: Class, unitId: Types.UnitID, amount: number): number
    if not self:GetUnitData(unitId) then
        return
    end

    local currentTakedowns = self:GetUnitTakedowns(unitId)
    local newTakedowns = currentTakedowns + amount

    local currentWorthiness = self:GetUnitWorthiness(unitId)
    local newWorthiness = math.min(currentWorthiness + amount, Information.StatPotential.MaxWorthiness)

    self:SetDeferred({ "UnitData", unitId, "TotalTakedowns" }, newTakedowns, 1)
    self:SetDeferred({ "UnitData", unitId, "Worthiness" }, newWorthiness, 1)
    return newTakedowns
end

function PlayerClass.AddUnitWorthiness(self: Class, unitId: Types.UnitID, amount: number)
    local currentWorthiness = self:GetUnitWorthiness(unitId)
    local newWorthiness = math.min(currentWorthiness + math.round(amount), Information.StatPotential.MaxWorthiness)
    self:Set({ "UnitData", unitId, "Worthiness" }, newWorthiness)
end

function PlayerClass.SetWorthinessForUnit(self: Class, unitId: Types.UnitID, amount: number)
    self:Set({ "UnitData", unitId, "Worthiness" }, amount)
end

function PlayerClass.GetUnitEquipmentData(self: Class, unitData: Types.UnitData)
    local unitEquipment = unitData.Equipment or {}
    local output = {}

    for index, equipmentId in unitEquipment do
        output[index] = self:GetEquipmentData(equipmentId)
    end
    return output
end

function PlayerClass.EquipAOEColor(self: Class, itemName: string, unitId: Types.UnitID)
    if not self:IsUnitManagementAllowed() then
        self:SendWarning("You can't manage units while in a match!")
        return
    end

    local assetInfo = Information:GetAsset(itemName) or {}
    assert(assetInfo.SubType == "AOEColor", `Player {self.Name} attempted to equip item {itemName} as AOE Color!`)
    assert(self:HasAsset(itemName), `Player {self.Name} attempted to equip an AOE Color they don't own!`)
    assert(self:GetUnitData(unitId), `Player {self.Name} attempted to equip an AOE Color to an unknown unit {unitId}`)

    if self:Get({ "UnitData", unitId, "AOEColor" }) == itemName then
        self:Set({ "UnitData", unitId, "AOEColor" }, nil)
    else
        self:Set({ "UnitData", unitId, "AOEColor" }, itemName)
    end
    self.UnitChanged:Fire(unitId)
end

function PlayerClass.UnequipAOEColor(self: Class, unitId: Types.UnitID, itemName: string)
    if not self:IsUnitManagementAllowed() then
        return
    end

    if self:Get({ "UnitData", unitId, "AOEColor" }) == itemName then
        self:Set({ "UnitData", unitId, "AOEColor" }, nil)
        self.UnitChanged:Fire(unitId)
    end
end

function PlayerClass.UnequipAOEColorFromAll(self: Class, itemName: string)
    for unitId, unitData in self:GetPlayerUnitData() do
        if unitData.AOEColor == itemName then
            self:UnequipAOEColor(unitId, itemName)
        end
    end
end

-- Adds the specified exp amount to the specified unit
function PlayerClass.AddUnitExp(self: Class, unitId: string, amount: number)
    local unitData = self:GetUnitData(unitId)
    local oldExp = unitData.EXP or 0
    local oldLevel = unitData.Level or 0

    local amount = amount
    local newExp = Information.UnitLevelInfo:ClampEXP(oldExp + amount)
    local newLevel = Information.UnitLevelInfo:GetLevel(newExp)

    self:SetValues({ "UnitData", unitId }, {
        EXP = newExp,
        Level = newLevel
    })

    if oldExp ~= newLevel then
        self:IncrementQuestObjective("LevelUnit", 1, {
            Asset = unitData.Asset,
            Level = newLevel,
            OldLevel = oldLevel
        })
        self.UnitChanged:Fire(unitId)
    end
end

-- Sets specified unit's total exp amount
function PlayerClass.SetUnitExp(self: Class, unitId: string, amount: number)
    local unitData = self:GetUnitData(unitId)
    local newExp = Information.UnitLevelInfo:ClampEXP(amount)
    local newLevel = Information.UnitLevelInfo:GetLevel(newExp)

    self:SetValues({ "UnitData", unitId }, {
        EXP = newExp,
        Level = newLevel
    })
end

function PlayerClass.FeedUnit(self: Class, unitId: string, items: { [Types.ItemName]: number })
    if not self:IsUnitManagementAllowed() then
        self:SendWarning("Unit management is currently disabled!")
        return
    end

    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local totalExp = 0
    local itemsToRemove = {}

    local expMultiplier = self:GetUnitExpMultiplier(unitId)
    local maxPossibleExp = (Information.UnitLevelInfo:GetMaxPossibleEXP() - unitData.EXP)

    for itemName, amount in items do
        local itemInfo = Information:GetAsset(itemName) or {}
        local expPerItem = itemInfo.EXP * expMultiplier
        local amount = math.floor(amount)
        assert(expPerItem ~= nil, `Invalid food item {itemName}`)
        assert(self:HasSufficientAsset(itemName, amount), `Player {self.Name} tried feeding more than they have`)

        local maxUsable = math.min(amount, math.ceil((maxPossibleExp - totalExp) / expPerItem))
        if maxUsable > 0 then
            totalExp += expPerItem * maxUsable
            itemsToRemove[itemName] = (itemsToRemove[itemName] or 0) + maxUsable
        end

        if totalExp >= maxPossibleExp then
            break
        end
    end

    for itemName, amount in itemsToRemove do
        self:RemoveItem(itemName, amount)
    end
    self:AddUnitExp(unitId, totalExp)

    self:IncrementQuestObjective("FeedUnitXP", totalExp, {
        Asset = unitData.Asset
    })
    Nodes.END_UI_NAVIGATION:FireClient(self.Player, "FeedUnit")
end

function PlayerClass.GetUnitFollowLimit(self: Class)
    return self:HasProduct("DisplayAllUnitsGamepass") and Information.MaxHotbarSlots or 3
end

function PlayerClass.ShouldShowUnitFollower(self: Class, slotIndex: string): boolean
    if self:IsInGame() then
        return false
    end

    local slotNum = tonumber(slotIndex)
    local hotbarData = self:GetHotbarData()
    local rank = 0

    for otherSlot in hotbarData do
        if tonumber(otherSlot) <= slotNum then
            rank += 1
        end
    end

    return rank <= self:GetUnitFollowLimit()
end

-- Adds the specified exp amount to all units currently equipped to the player's hotbar
function PlayerClass.AddExpToEquippedUnits(self: Class, amount: number)
    local hotbarData = self:GetHotbarData()

    for _, unitId in hotbarData do
        local expMultiplier = self:GetUnitExpMultiplier(unitId)
        self:AddUnitExp(unitId, amount * expMultiplier)
    end
end

function PlayerClass.GetInventoryLimit(self: Class, assetType: string, ignoreInventoryLimit: boolean?): number
    if not ignoreInventoryLimit then
        local inventoryLimitInfo = Information:GetInventoryLimitInfo(assetType) or {}
        local baseLimit = inventoryLimitInfo and inventoryLimitInfo.Limit or math.huge
        local extraLimit = self:GetInventoryExpansion(assetType)
        local productLimit = 0
        return baseLimit + extraLimit + productLimit
    end
    return math.huge
end

function PlayerClass.GetAssetInventoryLimit(self: Class, assetName: string, ignoreInventoryLimit: boolean?): number
    if not ignoreInventoryLimit then
        local assetType = Information:GetAssetType(assetName)
        local assetInventoryLimit = Information:GetAssetInventoryLimit(assetName, ignoreInventoryLimit)
        local typeInventoryLimit = self:GetInventoryLimit(assetType, ignoreInventoryLimit)
        return math.min(assetInventoryLimit, typeInventoryLimit)
    end
    return math.huge
end

function PlayerClass.GetInventoryAmount(self: Class, assetType: string): number
    local typeInfo = Information.AssetTypes[assetType] or {}
    local dataKey = typeInfo.DataKey
    local inventoryData = self:Get({ dataKey }) or {}
    return Utils:GetDictLength(inventoryData)
end

function PlayerClass.GetAssetAmount(self: Class, assetName: string): number
    local assetType = Information:GetAssetType(assetName)
    local typeInfo = Information.AssetTypes[assetType]
    assert(typeInfo, `Unknown assetType {assetType} assetName {assetName}`)

    local dataKey = typeInfo.DataKey
    local isStackable = typeInfo.Stackable
    local inventoryData = self:Get({ dataKey }) or {}

    if isStackable then
        -- Assets with non-unqiue IDs (Items, Emotes, etc)
        local assetData = inventoryData[assetName] or {}
        return assetData.Amount or 0
    else
        -- Assets with unique IDs (Units, Skins, etc)
        local count = 0
        for assetId, assetData in inventoryData do
            if assetData.Asset ~= assetName then
                continue
            end
            count += 1
        end
        return count
    end
end

function PlayerClass.CanReceiveAsset(
    self: Class,
    assetName: string,
    amount: number?,
    ignoreInventoryLimit: boolean?,
    enforceInventoryLimit: boolean?
): boolean
    local assetInfo = Information:GetAsset(assetName)
    if not assetInfo then
        return false
    end

    -- Unobtainable
    local isUnobtainable = assetInfo.Unobtainable
    if isUnobtainable and not ignoreInventoryLimit then
        return false
    end

    -- CanBypassLimit lets lootbox/capsule awards overflow Unit/Skin soft caps. Callers
    -- that spend currency (shops) pass enforceInventoryLimit to still block.
    local inventoryInfo = Information:GetInventoryLimitInfo(assetInfo.Type) or {}
    if inventoryInfo.CanBypassLimit and not enforceInventoryLimit then
        return true
    end

    -- Per item limit
    local amount = amount or 1
    local assetType = assetInfo.Type
    local receivableAmount = self:GetAssetReceivableAmount(assetName, amount, ignoreInventoryLimit)

    if receivableAmount ~= amount then
        return false
    end

    -- Instant redemption lootboxes
    local assetSubType = assetInfo.SubType
    if assetSubType == "Lootbox" and assetInfo.InstantRedemption and assetInfo.Rewards then
        local rewardPlan = LootboxRewards.CreatePlan(assetInfo.Rewards)
        if not rewardPlan then
            return false
        end
        local dailyData = self:Get({ "LootboxData", assetName, "Daily" })
        local resetKey = LootboxRewards.GetResetKey(os.time())
        local rewards = LootboxRewards.GetRewards(rewardPlan, dailyData, resetKey)
        local multipliedRewards = Information:MultiplyRewardEntries(rewards, amount)
        local canReceiveRewards = self:CanReceiveRewards(multipliedRewards)
        if not canReceiveRewards then
            return false
        end
    end
    return true
end

function PlayerClass.GetInventoryExpansion(self: Class, assetType: string): number
    return self:Get({ "InventoryExpansions", assetType }) or 0
end

function PlayerClass.SetInventoryExpansion(self: Class, assetType: string, amount: number)
    assert(Utils:VerifyNumber(amount), `Invalid amount {amount}`)
    self:ReconcileSet({ "InventoryExpansions", assetType }, amount)
end

function PlayerClass.ExpandInventoryLimit(self: Class, assetType: string, amount: number)
    local inventoryInfo = Information:GetInventoryLimitInfo(assetType)
    assert(inventoryInfo, `Inventory info not found for {assetType}`)
    assert(Utils:VerifyNumber(amount, nil, nil, true), `Invalid amount {amount}`)

    local currentExpansion = self:GetInventoryExpansion(assetType)
    local slotsLeft = math.max(inventoryInfo.MaxLimit - currentExpansion, 0)
    local allowedAmount = math.clamp(amount, 0, slotsLeft)
    if allowedAmount == 0 then
        return
    end

    local cost = inventoryInfo.SlotCost * allowedAmount
    if
        self:TryRemoveItem(inventoryInfo.SlotCurrency, cost, { SourceType = "ExpandInventory", SourceSku = assetType })
    then
        self:SetInventoryExpansion(assetType, currentExpansion + allowedAmount)
        self:SendSuccess(`Successfully increased {assetType} Inventory limit by {allowedAmount}!`)
    else
        self:SendWarning("You don't have enough for that!")
    end
end

-- // Equipment
function PlayerClass.GetEquipmentDataTemplate(
    self: Class,
    equipmentName: string,
    equipmentInfo: {},
    quality: number?
): {}
    return {
        Asset = equipmentName,

        Stats = self:RollEquipmentStats(equipmentName, quality),
        Passives = self:RollEquipmentPassives(equipmentName, quality),
        Abilities = self:RollEquipmentAbilities(equipmentName, quality),

        Equipped = nil,
        Locked = nil,
        Favorited = nil
    }
end

function PlayerClass.GetUnitEquipmentSlotTypes(self: Class, unitData: Types.UnitData)
    local unitName = unitData.Asset
    local unitInfo = Information.Units[unitName] or {}
    local rarity = unitInfo.Rarity or "Rare"
    local isEvolved = Information.Evolutions:IsEvolvedUnit(unitName)

    return Information.Equipment:GetSlotTypes(rarity, isEvolved, unitName)
end

function PlayerClass.GetCurrentEquippedID(self: Class, unitId: string, equipmentName: string): string?
    local unitData = self:GetUnitData(unitId)
    local equippedEquipment = unitData.Equipment or {}

    for _, equipmentId in equippedEquipment do
        local equippedName = self:GetEquipmentName(equipmentId)
        if equippedName == equipmentName then
            return equipmentId
        end
    end
    return
end

function PlayerClass.GetFreeEquipmentSlotIndex(self: Class, unitId: string, equipmentId: string): number?
    local unitData = self:GetUnitData(unitId)
    local slotTypes = self:GetUnitEquipmentSlotTypes(unitData)
    local equipmentName = self:GetEquipmentName(equipmentId)
    local equipmentType = Information.Equipment:GetEquipmentType(equipmentName)

    for slotIndex, slotType in slotTypes do
        local isAllowed = Information.Equipment:IsEquipmentTypeAllowed(equipmentType, slotType)
        if not isAllowed then
            continue
        end

        local dataIndex = tostring(slotIndex)
        local currentEquipmentId = self:Get({ "UnitData", unitId, "Equipment", dataIndex })
        if not currentEquipmentId then
            return slotIndex
        end
    end
end

function PlayerClass.GetEquipmentEquippedUnit(self: Class, equipmentId: Types.EquipmentID): boolean
    return self:Get({ "EquipmentData", equipmentId, "Equipped" })
end

function PlayerClass.EquipEquipment(
    self: Class,
    equipmentId: Types.EquipmentID,
    unitId: string,
    slotIndex: number?
): boolean
    local unitData = self:GetUnitData(unitId)
    local unitName = self:GetUnitName(unitId)
    local unitInfo = self:GetUnitInfo(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)
    assert(unitInfo, `Invalid unit {unitId} {unitData}`)

    local equipmentName = self:GetEquipmentName(equipmentId)
    local equipmentType = Information.Equipment:GetEquipmentType(equipmentName)

    if not slotIndex then
        slotIndex = self:GetFreeEquipmentSlotIndex(unitId, equipmentId)

        if not slotIndex then
            self:SendWarning(`That unit doesn't have an empty {string.lower(equipmentType)} equipment slot!`)
            return
        end
    end

    local slotTypes = self:GetUnitEquipmentSlotTypes(unitData)
    assert(Utils:VerifyNumber(slotIndex, 1, #slotTypes, true), `Invalid slotIndex {slotIndex}`)

    local equipmentData = self:GetEquipmentData(equipmentId)
    local equipmentInfo = self:GetEquipmentInfo(equipmentId)
    assert(equipmentData, `Equipment {equipmentId} not found in player's data!`)
    assert(equipmentInfo)

    local duplicateEquippedId = self:GetCurrentEquippedID(unitId, equipmentName)
    if duplicateEquippedId then
        self:UnequipEquipmentFromEquipmentID(duplicateEquippedId)
    end

    local slotType = slotTypes[slotIndex]
    local isAllowed = Information.Equipment:IsEquipmentTypeAllowed(equipmentType, slotType)
    assert(isAllowed, `Tried equipping {equipmentType} onto {slotType} slot`)

    local dataIndex = tostring(slotIndex)
    local currentEquipmentId = self:Get({ "UnitData", unitId, "Equipment", dataIndex })
    if currentEquipmentId then
        self:UnequipEquipmentFromEquipmentID(currentEquipmentId)
    end

    if equipmentData.Equipped then
        local equippedUnitId = self:GetEquipmentEquippedUnit(equipmentId)
        local equippedUnitInfo = self:GetUnitInfo(equippedUnitId)
        self:UnequipEquipmentFromEquipmentID(equipmentId)

        if equippedUnitInfo then
            self:SendWarning(`Unequipped {equipmentInfo.DisplayName} from {equippedUnitInfo.DisplayName}!`)
        end
    end

    local requiredUnit = equipmentInfo.Unit
    if requiredUnit and unitName ~= requiredUnit then
        local displayName = Information:GetAssetDisplayName(requiredUnit)
        self:SendWarning(`This equipment can only be equipped on {displayName}!`)
        return false
    end

    self:Set({ "EquipmentData", equipmentId, "Equipped" }, unitId)
    self:ReconcileSet({ "UnitData", unitId, "Equipment", dataIndex }, equipmentId)
    self:IncrementQuestObjective("EquipEquipment", 1, {
        AssetName = equipmentName,
        Equipment = equipmentName
    })
    self.UnitChanged:Fire(unitId)
    Nodes.END_UI_NAVIGATION:FireClient(self.Player, "EquipEquipment")

    return true
end

-- Generate randomized stat data for the specified equipment. forcedRoll - Forces the
-- specified value onto all rolled values currentData - If passed, keeps the current stat
-- type indexes, so equipment variants aren't rerolled.
function PlayerClass.RollEquipmentStats(
    self: Class,
    equipmentName: string,
    forcedRoll: number?,
    currentData: Types.EquipmentStatData?
)
    local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
    assert(equipmentInfo, `Gear info not found for {equipmentName}`)

    local expeditionLuckBonus = self:GetExpeditionUpgradeModifier({ "EquipmentRollLuckPower" })
    local currentData = currentData or {}
    local output = {}

    for index, statInfo in equipmentInfo.Stats do
        local possibleStats = statInfo.Types
        local currentTypeIndex = currentData[index] and (currentData[index].Type or 1)
        local typeIndex = currentTypeIndex or math.random(#possibleStats)
        local randomRange = Information.Equipment:GetRandomRange(1 + (expeditionLuckBonus / 100))
        local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

        output[index] = {
            Type = typeIndex,
            Value = forcedRoll or randomValue
        }
    end
    return output
end

-- Generate randomized passive data for the specified equipment. forcedRoll - Forces the
-- specified value onto all rolled values currentData - If passed, keeps the current
-- passive type indexes, so equipment variants aren't rerolled.
function PlayerClass.RollEquipmentPassives(
    self: Class,
    equipmentName: string,
    forcedRoll: number?,
    currentData: Types.EquipmentPassiveData?
)
    local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
    local passives = equipmentInfo.Passives or {}
    if #passives <= 0 then
        return
    end

    local expeditionLuckBonus = self:GetExpeditionUpgradeModifier({ "EquipmentRollLuckPower" })
    local currentData = currentData or {}
    local output = {}

    for index, possiblePassives in passives do
        local currentTypeIndex = currentData[index] and (currentData[index].Type or 1)
        local typeIndex = currentTypeIndex or math.random(#possiblePassives)
        local passiveName = possiblePassives[typeIndex]
        local passiveInfo = Information.Passives:GetInfo(passiveName)
        assert(passiveInfo, `Equipment {equipmentName} has an invalid passive {passiveName}`)

        local parameterRolls = {}
        for parameterIndex in passiveInfo.Parameters do
            local randomRange = Information.Equipment:GetRandomRange(1 + expeditionLuckBonus / 100)
            local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

            parameterRolls[parameterIndex] = forcedRoll or randomValue
        end

        output[index] = {
            Type = typeIndex,
            Values = parameterRolls
        }
    end
    return output
end

-- Generate randomized ability data for the specified equipment. forcedRoll - Forces the
-- specified value onto all rolled values currentData - If passed, keeps the current
-- ability type indexes, so equipment variants aren't rerolled.
function PlayerClass.RollEquipmentAbilities(
    self: Class,
    equipmentName: string,
    forcedRoll: number?,
    currentData: Types.EquipmentAbilityData?
)
    local equipmentInfo = Information.Equipment:GetInfo(equipmentName)
    local abilities = equipmentInfo.Abilities or {}
    if #abilities <= 0 then
        return
    end

    local expeditionLuckBonus = self:GetExpeditionUpgradeModifier({ "EquipmentRollLuckPower" })
    local currentData = currentData or {}
    local output = {}

    for index, possibleAbilities in abilities do
        local currentTypeIndex = currentData[index] and (currentData[index].Type or 1)
        local typeIndex = currentTypeIndex or math.random(#possibleAbilities)
        local abilityName = possibleAbilities[typeIndex]
        local abilityInfo = Information.Abilities:GetInfo(abilityName)
        assert(abilityInfo, `Equipment {equipmentName} has an invalid ability {abilityName}`)

        local parameterRolls = {}
        for parameterIndex in abilityInfo.Parameters do
            local randomRange = Information.Equipment:GetRandomRange(1 + expeditionLuckBonus)
            local randomValue = math.random(randomRange[1] * 100, randomRange[2] * 100) / 100

            parameterRolls[parameterIndex] = forcedRoll or randomValue
        end

        output[index] = {
            Type = typeIndex,
            Values = parameterRolls
        }
    end
    return output
end

function PlayerClass.AddEquipment(
    self: Class,
    equipmentName: string,
    quality: number?,
    extraData: {}?,
    ignoreInventoryLimit: boolean?
)
    local equipmentInfo = Information.Equipment.Info[equipmentName]
    assert(equipmentInfo, `Gear info not found for {equipmentName}`)
    if not self:CanReceiveAsset(equipmentName, 1, ignoreInventoryLimit) then
        return
    end

    local equipmentId = Information:GenerateAssetId(equipmentName)
    assert(equipmentId, `ID was not generated for {equipmentName}`)

    local dataTemplate = self:GetEquipmentDataTemplate(equipmentName, equipmentInfo, quality)
    local equipmentData = TableUtils.Merge(dataTemplate, (extraData or {}))
    self:Set({ "EquipmentData", equipmentId }, equipmentData)

    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = equipmentName,
        AssetType = "Equipment",
        SubType = equipmentInfo.SubType
    })
    self:AddToIndex("Equipment", equipmentName)
    return equipmentId, equipmentData
end

function PlayerClass.UnequipEquipmentFromEquipmentID(self: Class, equipmentId: Types.EquipmentID)
    local equippedUnitId = self:Get({ "EquipmentData", equipmentId, "Equipped" })
    if not equippedUnitId then
        return
    end

    self:Set({ "EquipmentData", equipmentId, "Equipped" }, nil)

    local equippedEquipment = self:Get({ "UnitData", equippedUnitId, "Equipment" })
    if equippedEquipment then
        for dataIndex, equippedId in equippedEquipment do
            if equippedId == equipmentId then
                self:Set({ "UnitData", equippedUnitId, "Equipment", dataIndex }, nil)
                self.UnitChanged:Fire(equippedUnitId)
                break
            end
        end
    end
end

function PlayerClass.UnequipEquipmentFromSlotIndex(self: Class, unitId: Types.UnitID, slotIndex: number | string)
    local dataIndex = tostring(slotIndex)
    local equipmentId = self:Get({ "UnitData", unitId, "Equipment", dataIndex })
    if not equipmentId then
        return
    end

    self:Set({ "UnitData", unitId, "Equipment", dataIndex }, nil)
    self.UnitChanged:Fire(unitId)

    local equipmentData = self:Get({ "EquipmentData", equipmentId })
    if equipmentData then
        self:Set({ "EquipmentData", equipmentId, "Equipped" }, nil)
    end
end

function PlayerClass.RemoveEquipment(self: Class, equipmentId: Types.EquipmentID)
    local equipmentData = self:Get({ "EquipmentData", equipmentId })
    assert(equipmentData, `Equipment with Id:{equipmentId} not found in {self.Player.Name} data!`)

    self:UnequipEquipmentFromEquipmentID(equipmentId)
    self:Set({ "EquipmentData", equipmentId }, nil)
end

-- // Hotbar
function PlayerClass.GetHotbarData(self: Class): { [string]: Types.UnitID }
    return self.Replica.Data.HotbarData
end

function PlayerClass.GetHotbarUnit(self: Class, slotIndex: string): Types.UnitID?
    local hotbarData = self:GetHotbarData()
    return hotbarData[slotIndex]
end

function PlayerClass.GetHotbarUnits(self: Class)
    local output = {}
    for _, unitId in self.Replica.Data.HotbarData do
        local unitData = self:GetUnitData(unitId)
        table.insert(output, unitData.Asset)
    end
    return output
end

function PlayerClass.FindHotbarIndex(self: Class, unitId: Types.UnitID): string?
    local hotbarData = self:GetHotbarData()
    local playerLevel = self:GetPlayerLevel()
    local maxSlots = Information.MaxHotbarSlots

    for index = 1, maxSlots do
        local slotIndex = tostring(index)
        local equippedId = hotbarData[slotIndex]

        if equippedId == unitId then
            return slotIndex
        end
    end
    return nil
end

function PlayerClass.FindEmptyHotbarSlot(self: Class)
    local hotbarData = self:GetHotbarData()
    local playerLevel = self:GetPlayerLevel()
    local maxSlots = Information.PlayerLevelInfo:GetMaxSlots(playerLevel)

    for index = 1, maxSlots do
        local slotIndex = tostring(index)
        if hotbarData[slotIndex] then
            continue
        end
        return slotIndex
    end
end

function PlayerClass.GetDuplicateEquippedUnit(self: Class, unitName: string): Types.UnitID?
    local _playerUnitData = self:GetPlayerUnitData()
    local hotbarData = self:GetHotbarData()

    local function isRequiredUnit(requiredUnit: string, evolvedUnit: string, depth: number): boolean
        if depth <= 0 then
            return false
        end
        local recipe = Information.Evolutions:GetRecipe(evolvedUnit)
        if not recipe then
            return false
        end

        for _, requirement in recipe.Requirements do
            if Information:GetAssetType(requirement.Asset) ~= "Unit" then
                continue
            end
            if requirement.Asset == requiredUnit then
                return true
            end
            if isRequiredUnit(requiredUnit, requirement.Asset, depth - 1) then
                return true
            end
        end
        return false
    end

    for _, unitId in hotbarData do
        local otherUnitName = self:GetUnitName(unitId)
        if otherUnitName == unitName then
            return unitId
        end

        if
            Information.Evolutions:AreRelatedUnits(unitName, otherUnitName, 2)
            or isRequiredUnit(unitName, otherUnitName, 2)
            or isRequiredUnit(otherUnitName, unitName, 2)
        then
            return unitId
        end

        -- if Information.Evolutions:GetFirstEvolvedUnit(unitName) == otherUnitName then
        -- return unitId end

        -- if Information.Evolutions:GetFirstEvolvedUnit(otherUnitName) == unitName then
        -- return unitId end
    end
    return
end

function PlayerClass.IsValidSlotIndex(self: Class, slotIndex: unknown): boolean?
    if type(slotIndex) ~= "string" then
        return
    end

    local numberIndex = tonumber(slotIndex)
    if not Utils:VerifyNumber(numberIndex, 1, Information.MaxHotbarSlots, true) then
        return
    end

    return true
end

function PlayerClass.EquipUnit(self: Class, unitId: Types.UnitID, slotIndex: string?): string?
    local slotIndex = slotIndex or self:FindEmptyHotbarSlot()
    local unitData = self:GetUnitData(unitId)

    if not unitData or unitData.Equipped then
        return
    end
    if self:FindHotbarIndex(unitId) then
        return
    end

    -- Need to shut this asserts because they spam in tester logs
    -- assert(unitData,`{self.Name} tried to equip unit that doesn't exist in inventory`)
    -- assert(not unitData.Equipped,
    -- `{self.Name} tried to equip an already equipped unit`) assert(not
    -- self:FindHotbarIndex(unitId),
    -- `{self.Name} tried to equip an already equipped unit`)

    if self:IsUnitInTrainingGrounds(unitId) then
        self:SendWarning("That unit is currently in your Training Grounds!")
        return
    end

    -- Just replace duplicate unit
    local duplicateUnitId = self:GetDuplicateEquippedUnit(unitData.Asset)
    local duplicateHotbarIndex = duplicateUnitId and self:FindHotbarIndex(duplicateUnitId)

    if duplicateUnitId and duplicateHotbarIndex then
        slotIndex = duplicateHotbarIndex
        for _ = 1, Information.MaxHotbarSlots do
            if not duplicateHotbarIndex then
                break
            end
            self:UnequipHotbarSlot(duplicateHotbarIndex)
            duplicateUnitId = self:GetDuplicateEquippedUnit(unitData.Asset)
            duplicateHotbarIndex = duplicateUnitId and self:FindHotbarIndex(duplicateUnitId)
        end
    end

    -- Verify Slot index
    if not self:IsValidSlotIndex(slotIndex) then
        self:SendWarning("You don't have any available slots!")
        return
    end

    -- Unequip previous unit
    if self:GetHotbarUnit(slotIndex) ~= nil then
        self:UnequipHotbarSlot(slotIndex)
    end

    self:Set({ "HotbarData", slotIndex }, unitId)
    self:Set({ "UnitData", unitId, "Equipped" }, true)
    self.UnitEquipped:Fire(unitId, slotIndex)

    if self:ShouldShowUnitFollower(slotIndex) then
        Nodes.UNIT_ADD_TO_PLAYER:FireAllClients(self.Player, unitId, {
            UnitData = unitData,
            SkinData = self:GetUnitEquippedSkinData(unitId),
            AccessoryData = self:GetUnitEquippedAccessoryData(unitId),
            HotbarSlot = slotIndex
        })
    end

    for otherSlot, otherUnitId in self:GetHotbarData() do
        if otherUnitId ~= unitId and not self:ShouldShowUnitFollower(otherSlot) then
            Nodes.UNIT_REMOVE_FOR_PLAYER:FireAllClients(self.Player, otherUnitId)
        end
    end

    return slotIndex
end

function PlayerClass.UnequipUnit(self: Class, unitId: Types.UnitID): boolean
    local slotIndex = self:FindHotbarIndex(unitId)
    if slotIndex then
        self:Set({ "HotbarData", slotIndex }, nil)
        self:Set({ "UnitData", unitId, "Equipped" }, nil)
        self.UnitUnequipped:Fire(unitId, slotIndex)
        Nodes.UNIT_REMOVE_FOR_PLAYER:FireAllClients(self.Player, unitId)
    end

    -- re calculate display unit limit
    for otherSlot, otherUnitId in self:GetHotbarData() do
        if self:ShouldShowUnitFollower(otherSlot) then
            local otherUnitData = self:GetUnitData(otherUnitId)
            if otherUnitData then
                Nodes.UNIT_ADD_TO_PLAYER:FireAllClients(self.Player, otherUnitId, {
                    UnitData = otherUnitData,
                    SkinData = self:GetUnitEquippedSkinData(otherUnitId),
                    AccessoryData = self:GetUnitEquippedAccessoryData(otherUnitId),
                    HotbarSlot = otherSlot
                })
            end
        end
    end

    return true
end

function PlayerClass.UnequipHotbarSlot(self: Class, slotIndex: string)
    local unitId = self:GetHotbarUnit(slotIndex)
    if unitId then
        return self:UnequipUnit(unitId)
    end
end

function PlayerClass.UnequipAllUnits(self: Class, nonFarmsOnly: boolean?)
    for slotIndex, unitId in self:GetHotbarData() do
        if nonFarmsOnly then
            local unitInfo = self:GetUnitInfo(unitId) or {}
            if unitInfo.Element == "Farm" then
                continue
            end
        end

        self:UnequipUnit(unitId)
    end
end

function PlayerClass.GetHotbarUnitsString(self: Class)
    local hotbarData = self:GetHotbarData()
    local output = {}
    for _, unitId in hotbarData or {} do
        local unitData = self:GetUnitData(unitId)
        table.insert(output, `{unitData.Asset}/{unitData.Trait}/{unitData.Level}`)
    end
    return output
end

-- // Accessories
function PlayerClass.GetAccessoryData(self: Class, accessoryId: Types.UUID): {}
    return self.Replica.Data.AccessoryData[accessoryId]
end

function PlayerClass.AddAccessory(self: Class, accessoryName: string, extraData: {}?, ignoreInventoryLimit: boolean?)
    local accessoryInfo = Information:GetAsset(accessoryName)
    assert(accessoryInfo, `Accessory info not found for accessory: {accessoryName}`)

    local accessoryId = Information:GenerateAssetId(accessoryName)
    assert(accessoryId, `ID was not generated for {self.Name}`)

    local allAccessories = self:Get({ "AccessoryData" })
    local _accessoriesCount = Utils:GetDictLength(allAccessories)

    local newAccessoryData = {
        -- Basic
        Asset = accessoryName,

        -- Misc
        ObtainedAt = os.time(),
        OwnerId = self.Player.UserId
    }

    self:Set({ "AccessoryData", accessoryId }, newAccessoryData)
    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = accessoryName,
        AssetType = "Accessory"
    })
    return accessoryId, newAccessoryData
end

function PlayerClass.RemoveAccessory(self: Class, accessoryId: Types.UUID)
    local accessoryData = self:GetAccessoryData(accessoryId)
    assert(accessoryData, `Accessory {accessoryId} not found in player's data!`)

    if accessoryData.Equipped then
        self:UnequipUnitAccessoryFromUnitID(accessoryData.Equipped)
    end
    self:Set({ "AccessoryData", accessoryId }, nil)

    return accessoryId
end

function PlayerClass.UnequipUnitAccessoryFromUnitID(self: Class, unitId: Types.UnitID)
    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local accessoryId = unitData.Accessory
    if not accessoryId then
        return
    end

    local unitInfo = Information:GetAsset(unitData.Asset)

    self:Set({ "UnitData", unitId, "Accessory" }, nil)
    self:Set({ "AccessoryData", accessoryId, "Equipped" }, nil)
    self:SendSuccess(`Successfully removed accessory from {unitInfo.DisplayName}`)

    self:UpdateUnitModel(unitId)
    return true
end

function PlayerClass.UnequipUnitAccessoryFromAccessoryID(self: Class, accessoryId: Types.UUID)
    local accessoryData = self:GetAccessoryData(accessoryId)
    assert(accessoryData, `Accessory {accessoryId} not found in player's data!`)

    local unitId = accessoryData.Equipped
    assert(unitId, `Accessory {accessoryId} is not equipped to any unit!`)

    return self:UnequipUnitAccessoryFromUnitID(unitId)
end

function PlayerClass.EquipUnitAccessory(self: Class, accessoryId: Types.UUID?, unitId: Types.UnitID)
    local unitData = self:GetUnitData(unitId)
    local accessoryData = self:GetAccessoryData(accessoryId)
    assert(unitData, `Unit {unitId} not found in player's data!`)
    assert(accessoryData, `Accessory {accessoryId} not found in player's data!`)
    assert(accessoryId, `Must have accessory id to equip to unit! {accessoryId}`)

    local currentAccessoryId = unitData.Accessory
    if currentAccessoryId and currentAccessoryId ~= accessoryId then
        self:Set({ "AccessoryData", currentAccessoryId, "Equipped" }, nil)
    end

    local currentUnitId = accessoryData.Equipped
    if currentUnitId and currentUnitId ~= unitId then
        self:Set({ "UnitData", currentUnitId, "Accessory" }, nil)
        self:UpdateUnitModel(currentUnitId)
    end

    local accessoryName, unitName = accessoryData.Asset, unitData.Asset
    local accessoryInfo = Information:GetAsset(accessoryName)
    assert(accessoryInfo, `Accessory {accessoryName} {accessoryId} has no info!`)

    self:Set({ "AccessoryData", accessoryId, "Equipped" }, unitId)
    self:Set({ "UnitData", unitId, "Accessory" }, accessoryId)
    self:SendSuccess(`Successfully equipped {accessoryInfo.DisplayName}!`)

    self:UpdateUnitModel(unitId)
    return true
end

--[[
to get count, just do #GetEquippedPlayerAccessoryIDs()
]]
function PlayerClass.GetEquippedPlayerAccessoryIds(self: Class): { Types.UUID }
    local allAccessories = self:Get({ "AccessoryData" }) or {}

    local playerEquippedIDs = {}
    for uid, accessoryData in allAccessories do
        if accessoryData.PlayerEquipped then
            table.insert(playerEquippedIDs, uid)
        end
    end
    return playerEquippedIDs
end

function PlayerClass.UnequipPlayerAccessory(self: Class, accessoryId: Types.UUID)
    local accessoryData = self:GetAccessoryData(accessoryId)
    if not accessoryData or not accessoryData.PlayerEquipped then
        return
    end

    self:Set({ "AccessoryData", accessoryId, "PlayerEquipped" }, nil)
    print("successfully wrote unequip player accessory data", self:Get({ "AccessoryData" }))
    Nodes.ACCESSORY_PLAYER_UPDATED:FireSelf(self.Player)
    return true
end

-- equip 1 accessory of each subtype onto player, 1 back, 1 hat, etc...
function PlayerClass.EquipPlayerAccessory(self: Class, accessoryId: Types.UUID): boolean
    local MAX_ACCESSORY_EQUIP_COUNT = 5 -- not really being used, old code
    local accessoryData = self:GetAccessoryData(accessoryId)
    if not accessoryData then
        warn(`Accessory {accessoryId} not found in player's data!`)
        return false
    end

    local equippedAccessories = self:GetEquippedPlayerAccessoryIds()
    if #equippedAccessories - 1 > MAX_ACCESSORY_EQUIP_COUNT then
        warn(`user is wearing too many accessories already:{#equippedAccessories}`)
        self:SendWarning(`You can only wear {MAX_ACCESSORY_EQUIP_COUNT} accessories at once!`)
        return false
    end

    if accessoryData.PlayerEquipped then
        return true -- already worn
    end

    if accessoryData.Equipped then -- if we decide to not allow you to wear an accessory that's on a tower
        -- self:UnequipUnitAccessoryFromAccessoryID(accessoryId)
    end

    local accessoryInfo = Information:GetAsset(accessoryData.Asset)
    assert(accessoryInfo, `Accessory {accessoryData.Asset} has no info!`)

    local subType = accessoryInfo.SubType
    assert(subType, `Accessory {accessoryData.Asset} has no SubType!`)

    for _, equippedId in equippedAccessories do
        local equippedData = self:GetAccessoryData(equippedId)
        if not equippedData then
            continue
        end
        local equippedInfo = Information:GetAsset(equippedData.Asset)
        if equippedInfo and equippedInfo.SubType == subType then
            self:UnequipPlayerAccessory(equippedId)
            break
        end
    end

    self:Set({ "AccessoryData", accessoryId, "PlayerEquipped" }, true)
    print("successfully wrote equip player accessory data", self:Get({ "AccessoryData" }))
    self:SendSuccess(`Successfully equipped {accessoryInfo.DisplayName}!`)
    Nodes.ACCESSORY_PLAYER_UPDATED:FireSelf(self.Player)
    return true
end

-- // Skins
function PlayerClass.GetSkinData(self: Class, skinId: Types.SkinID): {}
    return self.Replica.Data.SkinData[skinId]
end

function PlayerClass.AddSkin(self: Class, skinName: string, extraData: {}?, ignoreInventoryLimit: boolean?)
    local skinInfo = Information:GetAsset(skinName)
    assert(skinInfo, `Skin info not found for skin: {skinName}`)

    local skinId = Information:GenerateAssetId(skinName)
    assert(skinId, `ID was not generated for {self.Name}`)

    local allSkins = self:Get({ "SkinData" })
    local _skinCount = Utils:GetDictLength(allSkins)

    local newSkinData = {
        -- Basic
        Asset = skinName,

        -- Misc
        ObtainedAt = os.time(),
        OwnerId = self.Player.UserId
    }

    self:Set({ "SkinData", skinId }, newSkinData)
    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = skinName,
        AssetType = "Skin"
    })
    return skinId, newSkinData
end

function PlayerClass.RemoveSkin(self: Class, skinId: Types.SkinID)
    local skinData = self:GetSkinData(skinId)
    assert(skinData, `Skin {skinId} not found in player's data!`)

    if skinData.Equipped then
        self:UnequipUnitSkinFromUnitID(skinData.Equipped)
    end
    self:Set({ "SkinData", skinId }, nil)

    return skinId
end

function PlayerClass.UnequipUnitSkinFromUnitID(self: Class, unitId: Types.UnitID)
    local unitData = self:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local skinId = unitData.Skin
    if not skinId then
        return
    end

    local unitInfo = Information:GetAsset(unitData.Asset)

    self:Set({ "UnitData", unitId, "Skin" }, nil)
    self:Set({ "SkinData", skinId, "Equipped" }, nil)
    self:SendSuccess(`Successfully removed skin from {unitInfo.DisplayName}`)
    self:UpdateUnitModel(unitId)
    self.UnitChanged:Fire(unitId)

    return true
end

function PlayerClass.UnequipUnitSkinFromSkinID(self: Class, skinId: Types.SkinID)
    local skinData = self:GetSkinData(skinId)
    assert(skinData, `Skin {skinId} not found in player's data!`)

    local unitId = skinData.Equipped
    assert(unitId, `Skin {skinId} is not equipped to any unit!`)

    return self:UnequipUnitSkinFromUnitID(unitId)
end

function PlayerClass.EquipUnitSkin(self: Class, skinId: Types.SkinID, unitId: Types.UnitID)
    local unitData = self:GetUnitData(unitId)
    local skinData = self:GetSkinData(skinId)
    assert(unitData, `Unit {unitId} not found in player's data!`)
    assert(skinData, `Skin {skinId} not found in player's data!`)
    assert(skinId, `Must have skin id to equip to unit! {skinId}`)

    local skinName, unitName = skinData.Asset, unitData.Asset
    local skinInfo = Information:GetAsset(skinName)
    assert(skinInfo, `Skin {skinName} {skinId} has no info!`)
    assert(
        Information:IsUnitAllowed(skinInfo.Unit, unitName),
        `Skin {skinName} not allowed to be equipped on {unitName}!`
    )

    local currentSkinId = unitData.Skin
    if currentSkinId and currentSkinId ~= skinId then
        self:Set({ "SkinData", currentSkinId, "Equipped" }, nil)
    end

    local currentUnitId = skinData.Equipped
    if currentUnitId and currentUnitId ~= unitId then
        self:Set({ "UnitData", currentUnitId, "Skin" }, nil)
    end

    self:Set({ "SkinData", skinId, "Equipped" }, unitId)
    self:Set({ "UnitData", unitId, "Skin" }, skinId)
    self:SendSuccess(`Successfully equipped {skinInfo.DisplayName}!`)
    self:UpdateUnitModel(unitId)
    self.UnitChanged:Fire(unitId)
    return true
end

-- // Fishing Rods
function PlayerClass.GetFishingRodData(self: Class, fishingRodId: Types.FishingRodID): {}
    return self.Replica.Data.FishingRodData[fishingRodId]
end

function PlayerClass.HasFishingRod(self: Class, rodName: string): boolean
    for rodId, rodData in self.Replica.Data.FishingRodData or {} do
        if rodData.Asset == rodName then
            return true
        end
    end
    return false
end

function PlayerClass.AddFishingRod(self: Class, rodName: string, extraData: {}?, ignoreInventoryLimit: boolean?)
    local rodInfo = Information:GetAsset(rodName)
    assert(rodInfo, `Fishing Rod info not found for rod: {rodName}`)

    local fishingRodId = Information:GenerateAssetId(rodName)
    assert(fishingRodId, `ID was not generated for {self.Name}`)

    local newFishingRodData = {
        -- Basic
        Asset = rodName,

        -- Misc
        ObtainedAt = os.time(),
        OwnerId = self.Player.UserId
    }

    self:Set({ "FishingRodData", fishingRodId }, newFishingRodData)
    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = rodName,
        AssetType = "FishingRod"
    })
    return fishingRodId, newFishingRodData
end

function PlayerClass.RemoveFishingRod(self: Class, fishingRodId: Types.FishingRodID)
    local rodData = self:GetFishingRodData(fishingRodId)
    assert(rodData, `Fishing Rod {fishingRodId} not found in player's data!`)

    if rodData.Equipped then
        self:UnequipFishingRod(fishingRodId)
    end
    self:Set({ "FishingRodData", fishingRodId }, nil)

    return fishingRodId
end

function PlayerClass.GetEquippedFishingRod(self: Class): (Types.FishingRodID?, Types.AssetData?)
    for fishingRodId, rodData in self.Replica.Data.FishingRodData or {} do
        if rodData.Equipped then
            return fishingRodId, rodData
        end
    end
end

function PlayerClass.UnequipFishingRod(self: Class, fishingRodId: Types.FishingRodID)
    local rodData = self:GetFishingRodData(fishingRodId)
    assert(rodData, `Fishing Rod {fishingRodId} not found in player's data!`)

    if not rodData.Equipped then
        return
    end

    self:Set({ "FishingRodData", fishingRodId, "Equipped" }, nil)
    self.FishingRodUnequipped:Fire(fishingRodId)
    return true
end

function PlayerClass.EquipFishingRod(self: Class, fishingRodId: Types.FishingRodID)
    local rodData = self:GetFishingRodData(fishingRodId)
    assert(rodData, `Fishing Rod {fishingRodId} not found in player's data!`)

    if rodData.Equipped then
        return
    end

    local equippedId = self:GetEquippedFishingRod()
    if equippedId then
        self:UnequipFishingRod(equippedId)
    end

    self:Set({ "FishingRodData", fishingRodId, "Equipped" }, true)
    self.FishingRodEquipped:Fire(fishingRodId)
    return true
end

function PlayerClass.IncrementFishItemsUsed(self: Class, amount: number?)
    local stat = "FishItemsUsed"
    self:IncrementStat(stat, amount)
end

function PlayerClass.TryGiveRecyclingRod(self: Class, amount: number?)
    local stat = "FishCaught"

    -- Grant Recycling Rod
    local newStat = self:Get({ "Stats", stat })
    if (newStat or 0) >= 100 and not self:HasFishingRod("RecyclingRod") then
        self:AddFishingRod("RecyclingRod")
        self:PromptObtainedRewardSlots({ { Asset = "RecyclingRod", Amount = 1 } })
    end
end

-- // Payload
function PlayerClass.GetPayloadData(self: Class, payloadId: Types.PayloadID): {}
    -- Assign default payload into data.
    if payloadId == "DefaultPayload" and not self.Replica.Data.PayloadData["DefaultPayload"] then
        self:Set({ "PayloadData", "DefaultPayload" }, {
            Asset = "DefaultPayload",
            ObtainedAt = os.time(),
            OwnerId = self.Player.UserId
        })
    end

    return self.Replica.Data.PayloadData[payloadId]
end

function PlayerClass.AddPayload(self: Class, payloadName: string, extraData: {}?, ignoreInventoryLimit: boolean?)
    local payloadInfo = Information:GetAsset(payloadName)
    assert(payloadInfo, `Payload info not found for payload: {payloadName}`)

    local payloadId = Information:GenerateAssetId(payloadName)
    assert(payloadId, `ID was not generated for {self.Name}`)

    local newPayloadData = {
        -- Basic
        Asset = payloadName,

        -- Misc
        ObtainedAt = os.time(),
        OwnerId = self.Player.UserId
    }

    self:Set({ "PayloadData", payloadId }, newPayloadData)
    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = payloadName,
        AssetType = "Payload"
    })
    return payloadId, newPayloadData
end

function PlayerClass.RemovePayload(self: Class, payloadId: Types.PayloadID)
    local payloadData = self:GetPayloadData(payloadId)
    assert(payloadData, `Payload {payloadId} not found in player's data!`)

    if payloadData.Equipped then
        self:UnequipPayload(payloadId)
    end
    self:Set({ "PayloadData", payloadId }, nil)

    return payloadId
end

function PlayerClass.GetEquippedPayload(self: Class): (Types.PayloadID?, Types.AssetData?)
    for payloadId, payloadData in self.Replica.Data.PayloadData or {} do
        if payloadData.Equipped then
            return payloadId, payloadData
        end
    end
end

function PlayerClass.UnequipPayload(self: Class, payloadId: Types.PayloadID)
    local payloadData = self:GetPayloadData(payloadId)
    assert(payloadData, `Payload {payloadId} not found in player's data!`)

    if not payloadData.Equipped then
        return
    end

    self:Set({ "PayloadData", payloadId, "Equipped" }, nil)

    return true
end

function PlayerClass.EquipPayload(self: Class, payloadId: Types.PayloadID)
    local payloadData = self:GetPayloadData(payloadId)
    assert(payloadData, `Payload {payloadId} not found in player's data!`)

    if payloadData.Equipped then
        return
    end

    local equippedId = self:GetEquippedPayload()
    if equippedId then
        self:UnequipPayload(equippedId)
    end

    self:Set({ "PayloadData", payloadId, "Equipped" }, true)
    return true
end

-- // Settings Presets

local MAX_SETTINGS_PRESETS = 5

function PlayerClass.GetSettingsPresets(self: Class): {}
    return self:Get({ "SettingsPresets" }) or {}
end

function PlayerClass.SaveSettingsPreset(self: Class, presetName: string): boolean?
    if not self:Debounce("SaveSettingsPreset", 1) then
        self:SendWarning("Please wait before doing that again!")
        return
    end

    if not Utils:VerifyString(presetName, 30) then
        self:SendWarning("Invalid preset name!")
        return
    end

    local filteredName = Utils:GetFilteredText(self.Player, presetName)
    if filteredName ~= presetName then
        self:SendWarning("Preset name has been filtered!")
    end

    local presets = self:Get({ "SettingsPresets" }) or {}
    if #presets >= MAX_SETTINGS_PRESETS then
        self:SendWarning(`Max {MAX_SETTINGS_PRESETS} presets reached!`)
        return
    end

    local currentSettings = self:Get({ "Settings" }) or {}
    local currentKeybinds = self:Get({ "Keybinds" }) or {}

    for _, preset in presets do
        if preset.Name == filteredName then
            self:SendWarning(`You already have a preset named "{filteredName}"!`)
            return
        end

        print(preset.Keybinds or {}, currentKeybinds)

        if
            TableUtils.DeepCompare(preset.Values, currentSettings)
            and TableUtils.DeepCompare(preset.Keybinds or {}, currentKeybinds)
        then
            self:SendWarning(`Your current settings already match preset "{preset.Name}"!`)
            return
        end
    end

    table.insert(presets, {
        Name = filteredName,
        Values = TableUtils.Copy(currentSettings, true),
        Keybinds = TableUtils.Copy(currentKeybinds, true)
    })

    self:Set({ "SettingsPresets" }, presets)
    self:ReconcileSet({ "EquippedSettingPreset" }, #presets)

    self:SendSuccess(`Saved preset "{filteredName}"!`)
    return true
end

function PlayerClass.LoadSettingsPreset(self: Class, presetIndex: number): boolean?
    if not self:Debounce("LoadSettingsPreset", 1) then
        self:SendWarning("Please wait before doing that again!")
        return
    end

    local presets = self:Get({ "SettingsPresets" }) or {}
    local preset = presets[presetIndex]
    if not preset then
        self:SendWarning("Preset not found!")
        return
    end

    local hasChanged = false

    for setting, defaultValue in Information.Settings.Default do
        local newValue = preset.Values[setting]
        if newValue == nil then
            newValue = defaultValue
        end
        if typeof(newValue) ~= typeof(defaultValue) then
            continue
        end

        local verification = Information.Settings.Verification[setting]
        if verification and not verification(newValue) then
            continue
        end

        local currentValue = self:Get({ "Settings", setting })
        if currentValue == nil then
            currentValue = defaultValue
        end
        if TableUtils.DeepCompare(newValue, currentValue) then
            continue
        end

        hasChanged = true
        local storedValue = if TableUtils.DeepCompare(newValue, defaultValue) then nil else newValue
        self:Set({ "Settings", setting }, storedValue)
        Nodes.PLAYER_SETTING_CHANGED:Fire(self.Player, setting, storedValue)
    end

    local presetKeybinds = preset.Keybinds or {}
    local currentKeybinds = self:Get({ "Keybinds" }) or {}

    if not TableUtils.DeepCompare(presetKeybinds, currentKeybinds) then
        hasChanged = true

        local allBindingNames = {}

        for _, tbl in { presetKeybinds, currentKeybinds } do
            for bindingName in tbl do
                allBindingNames[bindingName] = true
            end
        end

        for bindingName in allBindingNames do
            local presetBindings = presetKeybinds[bindingName] or {}
            local currentBindings = currentKeybinds[bindingName] or {}

            local allInputNames = {}

            for _, tbl in { presetBindings, currentBindings } do
                for bindingName in tbl do
                    allInputNames[bindingName] = true
                end
            end

            for inputName in allInputNames do
                local newKeyCodeName = presetBindings[inputName]

                if newKeyCodeName == currentBindings[inputName] then
                    continue
                end
                self:ReconcileSet({ "Keybinds", bindingName, inputName }, newKeyCodeName)
            end
        end
    end

    self:ReconcileSet({ "EquippedSettingPreset" }, presetIndex)

    if not hasChanged then
        self:SendWarning("You already have this preset loaded!")
        return
    end
    self:SendSuccess(`Loaded preset "{preset.Name}"!`)
    return true
end

function PlayerClass.RenameSettingsPreset(self: Class, presetIndex: number, newName: string): boolean?
    if not self:Debounce("RenameSettingsPreset", 1) then
        self:SendWarning("Please wait before doing that again!")
        return
    end

    if not Utils:VerifyString(newName, 30) then
        self:SendWarning("Invalid preset name!")
        return
    end

    local filteredName = Utils:GetFilteredText(self.Player, newName)
    if filteredName ~= newName then
        self:SendWarning("Preset name has been filtered!")
    end

    local presets = self:Get({ "SettingsPresets" }) or {}
    local preset = presets[presetIndex]
    if not preset then
        self:SendWarning("Preset not found!")
        return
    end

    for index, existingPreset in presets do
        if index ~= presetIndex and existingPreset.Name == filteredName then
            self:SendWarning(`You already have a preset named "{filteredName}"!`)
            return
        end
    end

    preset.Name = filteredName
    self:Set({ "SettingsPresets" }, presets)
    self:SendSuccess(`Renamed preset to "{filteredName}"!`)
    return true
end

function PlayerClass.DeleteSettingsPreset(self: Class, presetIndex: number): boolean?
    local presets = self:Get({ "SettingsPresets" }) or {}
    if not presets[presetIndex] then
        return
    end
    table.remove(presets, presetIndex)
    self:Set({ "SettingsPresets" }, presets)
    return true
end

-- // Assets

function PlayerClass.HasAsset(self: Class, assetName: string): boolean
    return self:GetAssetAmount(assetName) > 0
end

function PlayerClass.HasSufficientAsset(self: Class, assetName: string, amount: number): boolean
    local currentAmount = self:GetAssetAmount(assetName)
    return currentAmount >= amount
end

function PlayerClass.GetCappedAssetAmount(self: Class, assetName: string, amount: number): number
    local currentAmount = self:GetAssetAmount(assetName)
    local cappedAmount = math.min(currentAmount + amount, Information.MaxSafeNumber)
    local receivableAmount = cappedAmount - currentAmount
    return receivableAmount
end

function PlayerClass.GetAssetReceivableAmount(
    self: Class,
    assetName: string,
    amount: number,
    ignoreInventoryLimit: number?
): number
    local assetInfo = Information:GetAsset(assetName)
    if not assetInfo then
        return 0
    end
    if assetInfo.Unobtainable and not ignoreInventoryLimit then
        return 0
    end

    if ignoreInventoryLimit then
        return amount
    end

    local isStackable = Information:IsAssetStackable(assetName)
    local inventoryLimit = self:GetAssetInventoryLimit(assetName, ignoreInventoryLimit)
    local currentAmount = if isStackable
        then self:GetAssetAmount(assetName)
        else self:GetInventoryAmount(assetInfo.Type)
    local spaceLeft = math.max(inventoryLimit - currentAmount, 0)
    return math.min(amount, spaceLeft)
end

function PlayerClass.LogEconomyEvent(self: Class, assetName: string, amount: number, rewardSource: Types.RewardSource)
    local rewardSource = rewardSource or {}
    local transactionType = rewardSource.SourceType or "Unknown"
    local itemSku = rewardSource.SourceSku or nil

    -- warn(rewardSource, debug.traceback())
    Nodes.LOG_ECONOMY_EVENT:FireSelf(self.Player, assetName, amount, transactionType, itemSku)
end

function PlayerClass.AddItem(
    self: Class,
    itemName: string,
    amount: number?,
    ignoreInventoryLimit: number?,
    source: Types.RewardSource?
): boolean
    local assetType = Information:GetAssetType(itemName)
    assert(assetType == "Item", `Asset {itemName} is not a valid item!`)

    return self:AddStackableAsset(itemName, amount, ignoreInventoryLimit, source)
end

function PlayerClass.RemoveItem(self: Class, itemName: string, amount: number, source: Types.RewardSource)
    local currentAmount = self:GetAssetAmount(itemName)
    local hasItemLeft = currentAmount > amount

    if hasItemLeft then
        self:Set({ "ItemData", itemName, "Amount" }, currentAmount - amount)
    else
        self:Set({ "ItemData", itemName }, nil)
    end

    if itemName == "Gem" then
        self:IncrementStat("GemsSpent", amount)
    end

    self:IncrementQuestObjective("SpendAsset", amount, {
        AssetName = itemName,
        AssetType = "Item"
    })
    self:LogEconomyEvent(itemName, -amount, source)

    local assetInfo = Information:GetAsset(itemName) or {}
    if not hasItemLeft and assetInfo.SubType == "AOEColor" then
        self:UnequipAOEColorFromAll(itemName)
    end
end

function PlayerClass.TryRemoveItem(self: Class, itemName: string, amount: number, source: Types.RewardSource?): boolean
    if self:HasSufficientAsset(itemName, amount) then
        self:RemoveItem(itemName, amount, source)
        return true
    end
    return false
end

function PlayerClass.UseConsumable(self: Class, itemName: string)
    local itemInfo = Information:GetAsset(itemName)
    assert(itemInfo, `Unable to find info for {itemName}`)

    local isRemoved = self:TryRemoveItem(itemName, 1)
    assert(isRemoved, `{self.Player.Name} tried to use item they don't have`)
end

function PlayerClass.UsePocketRift(self: Class)
    assert(usePocketRift, "Pocket rift use has not been configured.")(self)
end

function PlayerClass.UseCrumblingFragment(self: Class)
    if self:IsInGamePlace() or self:IsInGame() or self:IsInAFKChamber() then
        self:Debounce("UseCrumblingFragment", 1, function()
            self:SendWarning("You can only use a CrumblingFragment in the lobby!")
        end)
        return
    end

    if self:GetAssetAmount("CrumblingFragment") < 1 then
        return
    end

    Nodes.PROMPT_CRUMBLING_FRAGMENT:FireClient(self.Player)
end

function PlayerClass.Request_UseItem(self: Class, itemName: string, ...: any)
    local itemInfo = Information:GetAsset(itemName)
    if not itemInfo or itemInfo.DirectUseDisabled then
        return
    end

    local handler = require(script.Parent.ItemUseHandlers).Get(itemName, itemInfo)
    if handler then
        return handler.Use(self)
    end

    local args = { ... } -- Do not directly pass variadic args for safety

    if itemName == "CrumblingFragment" then
        return self:UseCrumblingFragment()
    elseif itemName == "PocketRift" then
        return self:UsePocketRift()
    elseif itemInfo.SubType == "Potion" then
        return self:UsePotion(itemName)
    elseif itemInfo.SubType == "Lootbox" then
        local playerLimitConfirmed = args[1]
        return self:OpenLootbox(itemName, nil, nil, playerLimitConfirmed)
    elseif itemInfo.SubType == "AOEColor" then
        local unitId = args[1]
        return self:EquipAOEColor(itemName, unitId)

        -- elseif itemInfo.SubType == "Consumable" then return
        -- self:UseConsumable(itemName)
    end
end

function PlayerClass.EquipItem(self: Class, itemName: string)
    if not self:HasAsset(itemName) then
        return
    end

    local itemInfo = Information:GetAsset(itemName)
    if not itemInfo or not Information.EquipableSubTypes[itemInfo.SubType] then
        return
    end

    self:Set({ "ItemData", itemName, "Equipped" }, true)
end

function PlayerClass.UnequipItem(self: Class, itemName: string)
    self:Set({ "ItemData", itemName, "Equipped" }, false)
end

function PlayerClass.AddBattlepassEXP(self: Class, assetName: string, amount: number?)
    for battlepassId, battlepassInfo in Information.Battlepass.Battlepasses do
        if battlepassInfo.EXP == assetName then
            Nodes.ADD_BATTLEPASS_EXP:FireSelf(self.Player, battlepassId, amount)
        end
    end
end

-- // Potions
function PlayerClass.GetPotionData(self: Class, potionName: string): Types.PotionData?
    return self:Get({ "PotionData", potionName })
end

function PlayerClass.GetPotionsData(self: Class): { [string]: Types.PotionData? }
    return self:Get({ "PotionData" }) or {}
end

function PlayerClass.GetPotionStartTime(self: Class, potionName: string): number?
    local startTimes = self:SessionGet({ "PotionStartTime" }) or {}
    return startTimes[potionName]
end

function PlayerClass.UpdatePotionStartTime(self: Class, potionName: string, startTime: number?)
    local startTime = startTime or os.time()
    if not self:GetPotionStartTime(potionName) then
        self:SessionReconcileSet({ "PotionStartTime", potionName }, startTime)
    end
end

function PlayerClass.ResetPotionStartTime(self: Class)
    self:SessionSet({ "PotionStartTime" }, nil)
end

function PlayerClass.GetTotalPotionsMulti(self: Class, effectName: string): (number, { [string]: number })
    local potionsData = self:GetPotionsData()
    local sources = {}
    local totalMulti = 0

    for potionName, potionData in potionsData do
        local potionInfo = Information.Potions:GetInfo(potionName)
        if not potionInfo then
            continue
        end
        if not potionInfo[effectName] then
            continue
        end
        if not tonumber(potionInfo[effectName]) then
            continue
        end

        local boost = (potionInfo[effectName] / 100)
        totalMulti += boost
        sources[potionName] = boost
    end

    return totalMulti, sources
end

function PlayerClass.IsPotionActive(self: Class, potionName: string): boolean
    local potionData = self:GetPotionData(potionName)
    if not potionData then
        return false
    end

    if potionData.Stacks and potionData.Stacks <= 0 then
        return false
    end

    local remainingTime = self:GetPotionRemainingTime(potionName)
    if remainingTime and remainingTime <= 0 then
        return false
    end
    return true
end

function PlayerClass.GetPotionStacks(self: Class, potionName: string): number
    local potionData = self:GetPotionData(potionName)
    if not self:IsPotionActive(potionName) then
        return 0
    end
    return potionData.Stacks or 1
end

function PlayerClass.GetPotionRemainingTime(self: Class, potionName: string): number?
    local potionData = self:GetPotionData(potionName)
    if not potionData or not potionData.RemainingTime then
        return
    end

    local potionStartTime = self:GetPotionStartTime(potionName)
    if not potionStartTime then
        return
    end

    local endTime = potionStartTime + potionData.RemainingTime
    local remaining = endTime - os.time()
    return math.max(0, remaining)
end

function PlayerClass.UpdatePotionRemainingTime(self: Class, potionName: string)
    local potionData = self:GetPotionData(potionName)
    if not potionData or not potionData.RemainingTime then
        return
    end

    local newRemainingTime = self:GetPotionRemainingTime(potionName)
    if not newRemainingTime then
        return
    end

    self:Set({ "PotionData", potionName, "RemainingTime" }, newRemainingTime)
end

function PlayerClass.UsePotion(self: Class, potionName: string)
    local potionInfo = Information.Potions:GetInfo(potionName)
    assert(potionInfo, `Unable to find info for potion {potionName}`)

    local potionData = self:GetPotionData(potionName)
    if potionData and not potionInfo.CanStack then
        warn(`Can't stack potion {potionName}`)
        return
    end

    local isRemoved = self:TryRemoveItem(potionName, 1)
    assert(isRemoved, `{self.Player.Name} tried to use potion they don't have`)

    local newPotionData = {}
    if not potionInfo.Duration or math.isinf(potionInfo.Duration) then
        newPotionData.Stacks = (potionData and potionData.Stacks or 0) + 1
    elseif potionInfo.Duration then
        newPotionData.RemainingTime = (potionData and potionData.RemainingTime or 0) + potionInfo.Duration
    end

    self:Set({ "PotionData", potionName }, newPotionData)
    self:UpdatePotionStartTime(potionName)
    self:UpdateSessionBoosts()
end

function PlayerClass.RemovePotion(self: Class, potionName: string, amount: number?)
    local amount = amount or 1
    local potionData = self:GetPotionData(potionName)
    if not potionData then
        return
    end

    local potionInfo = Information.Potions:GetInfo(potionName)
    if not potionInfo and potionData then
        self:Set({ "PotionData", potionName }, nil)
        self:SessionSet({ "PotionStartTime", potionName }, nil)
        return
    end

    if potionData.Stacks then
        potionData.Stacks -= amount
    end

    if potionData.RemainingTime then
        potionData.RemainingTime -= (amount * potionInfo.Duration)
    end

    if self:IsPotionActive(potionName) then
        self:Set({ "PotionData", potionName }, potionData)
    else
        self:Set({ "PotionData", potionName }, nil)
        self:SessionSet({ "PotionStartTime", potionName }, nil)
        self:UpdateSessionBoosts()
        print("Removed", self:GetPotionsData())
    end
end

function PlayerClass.UpdatePotionsState(self: Class)
    local potionsData = self:GetPotionsData()
    for potionName in potionsData do
        if self:IsPotionActive(potionName) then
            continue
        end
        self:RemovePotion(potionName)
    end
end

-- // Lootbox/Capsules playerLimitConfirmed - Player confirmed that they're ok with losing
-- excess rewards due to inventory limits. If false and unable to receive any of the
-- rewards, cancel
local function openLootbox(
    self: Class,
    itemName: string,
    amount: number?,
    hideObtainedPrompt: boolean?,
    playerLimitConfirmed: boolean?
)
    local itemInfo = Information:GetAsset(itemName)
    assert(itemInfo, `Item info not found for {itemName}`)

    local rewardPlan, planError = LootboxRewards.CreatePlan(itemInfo.Rewards)
    if not rewardPlan then
        warn(`Cannot open {itemName}: {planError}`)
        self:SendWarning("This reward box is temporarily unavailable.")
        return
    end

    for _, fallback in rewardPlan.Fallbacks do
        if not Information:GetAsset(fallback.Asset) then
            warn(`Cannot open {itemName}: unknown daily cap replacement {fallback.Asset}`)
            self:SendWarning("This reward box is temporarily unavailable.")
            return
        end
    end

    local resetKey = LootboxRewards.GetResetKey(os.time())
    local dailyData = self:Get({ "LootboxData", itemName, "Daily" })
    local entries = LootboxRewards.GetRewards(rewardPlan, dailyData, resetKey)

    if not playerLimitConfirmed then
        local canReceive, excessAssets = self:CanReceiveRewards(entries)
        if not canReceive then
            self:SendWarning(`Inventory limit for {excessAssets} reached!`, 1)
            return
        end
    end

    local amount = amount or 1
    local source: Types.RewardSource = { SourceType = "LootBox", SourceSku = itemName }

    local isValidAmount = Utils:VerifyNumber(amount, 1, 100_000, true)
    assert(isValidAmount, `Invalid amount!`)

    local isRemoved = self:TryRemoveItem(itemName, amount or 1, source)
    if not isRemoved then
        return
    end

    local assetIds, dataEntries, specialEntries = {}, {}, {}

    for _ = 1, amount do
        -- Rebuild after every award so a bulk opening cannot run past a cap.
        resetKey = LootboxRewards.GetResetKey(os.time())
        dailyData = self:Get({ "LootboxData", itemName, "Daily" })
        local rewardIndexes
        entries, rewardIndexes = LootboxRewards.GetRewards(rewardPlan, dailyData, resetKey)
        local entry
        local entryIndex

        -- force the reward if we've hit its pity, don't check if "Claimed" already when
        -- giving out pity, rn we give pity infinitely
        for index, rewardEntry in entries do
            local currentPity = self:GetLootboxPityData(itemName, rewardEntry.Asset).Pity or 0
            if rewardEntry.Pity and currentPity + 1 >= rewardEntry.Pity then
                warn(`forcing reward {rewardEntry.Asset} for {itemName} because we've hit its pity`)
                entry = rewardEntry
                entryIndex = index
                break
            end
        end

        -- otherwise just do a normal weighted roll
        if not entry then
            local plan = LootPlan.newSingle()
            local entryMap = {}

            for i, rewardEntry in entries do
                local key = tostring(i)
                local weight = rewardEntry.Weight or rewardEntry.Chance or 1
                plan:AddLoot(key, weight)
                entryMap[key] = rewardEntry
            end

            local rolledKey = plan:GetRandomLoot()
            entry = entryMap[rolledKey]
            entryIndex = tonumber(rolledKey)
        end

        if entry then
            local addedIds, _, rewardEntries = self:AddRewardEntry(entry, entry.IsSpecial == true, source)

            -- Count successful drops once, regardless of stack size or auto-selling.
            local rewardIndex = rewardIndexes[entryIndex]
            if next(rewardEntries) and rewardPlan.Replacements[rewardIndex] then
                local originalEntry = rewardPlan.Rewards[rewardIndex]
                local progress = LootboxRewards.GetProgress(dailyData, rewardIndex, originalEntry, resetKey)
                if not dailyData or dailyData.ResetKey ~= resetKey then
                    self:ReconcileSet({ "LootboxData", itemName, "Daily" }, {
                        ResetKey = resetKey,
                        Counts = {}
                    })
                end
                local entryKey = LootboxRewards.GetEntryKey(rewardIndex, originalEntry)
                self:ReconcileSet({ "LootboxData", itemName, "Daily", "Counts", entryKey }, progress + 1)
            end

            for index, rewardEntry in rewardEntries do
                local assetId = addedIds[index]
                local assetName = rewardEntry.Asset
                local assetData = rewardEntry.Data
                local isShiny = assetData and assetData.Shiny
                local settingKey = if isShiny then `{assetName}_Shiny` else assetName
                if self:Get({ "Settings", "LootboxAutoSell", itemName, settingKey }) and assetId then
                    local assetType = Information:GetAssetType(assetName)
                    if self:SellAsset(assetType, assetId) then
                        rewardEntry.Sold = true -- banner does this, should show up in ui i think
                    end
                end
            end

            TableUtils.MutExtend(assetIds, addedIds)
            TableUtils.MutExtend(dataEntries, rewardEntries)

            if entry.IsSpecial then
                -- Do not prompt auto sold prize entries
                local unsoldEntries = {}
                for index, rewardEntry in rewardEntries do
                    if rewardEntry.Sold then
                        continue
                    end
                    table.insert(unsoldEntries, rewardEntry)
                end

                TableUtils.MutExtend(specialEntries, unsoldEntries)
            end

            -- Inventory limit likely reached
            if not next(rewardEntries) then
                local displayName = Information:GetAssetDisplayName(entry.Asset)
                self:SendWarning(`Inventory limit reached for {displayName}!`, 0.5)
            end

            -- increment pity for misses, reset whatever we just got
            local updatedPity = {}
            for _, rewardEntry in entries do
                if not rewardEntry.Pity or updatedPity[rewardEntry.Asset] then
                    continue
                end
                updatedPity[rewardEntry.Asset] = true
                if rewardEntry.Asset == entry.Asset then
                    self:SetLootboxPity(itemName, rewardEntry.Asset, 0, true)
                else
                    local currentPity = self:GetLootboxPityData(itemName, rewardEntry.Asset).Pity or 0
                    self:SetLootboxPity(itemName, rewardEntry.Asset, math.min(currentPity + 1, rewardEntry.Pity))
                end
            end
        end
    end

    if #specialEntries > 0 then
        self:PromptObtainedRewards(specialEntries)
    end
    if #dataEntries > 0 and not hideObtainedPrompt then
        self:PromptObtainedRewardSlots(dataEntries)
    end

    self:IncrementStat(`OpenLootbox_{itemName}`, amount)
    self:IncrementQuestObjective("OpenLootbox", amount, {
        AssetName = itemName
    })
    return assetIds, dataEntries
end

function PlayerClass.OpenLootbox(
    self: Class,
    itemName: string,
    amount: number?,
    hideObtainedPrompt: boolean?,
    playerLimitConfirmed: boolean?
)
    local pendingKey = `OpenLootbox_{itemName}`
    if self.PendingKeys[pendingKey] then
        return
    end

    self.PendingKeys[pendingKey] = 1
    local results = table.pack(pcall(openLootbox, self, itemName, amount, hideObtainedPrompt, playerLimitConfirmed))
    self.PendingKeys[pendingKey] = nil
    if not results[1] then
        error(results[2], 0)
    end
    return table.unpack(results, 2, results.n)
end

-- // Requirements
function PlayerClass.HasRequiredData(self: Class, data: { [string]: any }, requiredData: { [string]: any }?)
    local requiredData = requiredData or {}

    if data.Favorited then
        return false
    end
    for key, value in requiredData do
        if data[key] ~= value then
            return false
        end
    end
    return true
end

function PlayerClass.GetMatchingAmount(self: Class, assetName: string, requiredData: { [string]: any }?)
    local assetInfo = Information:GetAsset(assetName)
    assert(assetInfo, `Unknown asset requirement {assetName}`)

    local dataType = Information:GetAssetInventoryKey(assetName)
    local inventoryData = self:Get({ dataType }) or {}
    local amount = 0

    for id, data in inventoryData do
        local data = if type(data) == "table" then data else {}
        local isMatching = id == assetName or data.Asset == assetName
        if not isMatching or not self:HasRequiredData(data, requiredData) then
            continue
        end

        amount += data.Amount or 1
    end
    return amount
end

function PlayerClass.HasRecipe(self: Class, recipe: Types.Recipe, amount: number?): boolean
    local requirements = recipe.Requirements or {}

    for index, requirement in requirements do
        if not self:HasRequirement(requirement, amount) then
            return false
        end
    end
    return true
end

function PlayerClass.GetRequirementRemovals(
    self: Class,
    requirementInfo: Types.RequirementInfo,
    amount: number?
): { Type: string, ID: string, Amount: number }?
    local amount = amount or 1
    local requiredAmount = math.max(0, requirementInfo.Amount or 1) * amount
    if requiredAmount == 0 then
        return true
    end

    local assetName = requirementInfo.Asset
    local requiredData = requirementInfo.RequiredData
    local assetType = Information:GetAssetType(assetName)
    local inventoryKey = Information:GetAssetInventoryKey(assetName)
    local inventoryData = self:Get({ inventoryKey }) or {}
    local toRemove = {}

    -- Stacked Data
    local stackedData = inventoryData[assetName]
    if type(stackedData) == "table" and self:HasRequiredData(stackedData, requiredData) then
        local stackedAmount = stackedData.Amount or 0

        if stackedAmount > 0 then
            local removeAmount = math.min(stackedAmount, requiredAmount)
            table.insert(toRemove, { Type = assetType, ID = assetName, Amount = removeAmount })
            requiredAmount -= removeAmount
        end
    end

    -- Unstacked Data
    if requiredAmount > 0 then
        local candidates = {}

        for assetId, assetData in inventoryData do
            if assetData.Asset ~= assetName then
                continue
            end
            if not self:HasRequiredData(assetData, requiredData) then
                continue
            end

            table.insert(candidates, { ID = assetId, Amount = assetData.Amount or 1 })
        end

        -- can sort candidates by level or by something here table.sort(candidates,
        -- function(a,b) return a.ID < b.ID end)

        for _, candidate in candidates do
            if requiredAmount <= 0 then
                break
            end

            local removeAmount = math.min(candidate.Amount, requiredAmount)
            table.insert(toRemove, { Type = assetType, ID = candidate.ID, Amount = removeAmount })
            requiredAmount -= removeAmount
        end
    end

    if requiredAmount <= 0 then
        return toRemove
    end
end

function PlayerClass.HasRequirement(self: Class, requirementInfo: Types.RequirementInfo, amount: number?): boolean
    local assetName = requirementInfo.Asset
    local assetInfo = Information:GetAsset(assetName)
    assert(assetInfo, `Unknown asset requirement {assetName}`)

    local dataType = Information:GetAssetInventoryKey(assetName)
    assert(dataType, `Unknown InventoryDataKey for assetName {assetName}`)

    local amount = amount or 1
    local requiredAmount = requirementInfo.Amount or 1
    local ownedAmount = self:GetMatchingAmount(assetName, requirementInfo.RequiredData)
    return ownedAmount >= requiredAmount * amount
end

function PlayerClass.TryRemoveRequirements(
    self: Class,
    requirements: { Types.RequirementInfo },
    amount: number?,
    source: Types.RewardSource?
): boolean
    local removals = {}

    for index, requirementInfo in requirements do
        local toRemove = self:GetRequirementRemovals(requirementInfo, amount)
        if not toRemove then
            return false
        end

        table.insert(removals, toRemove)
    end

    for _, toRemove in removals do
        for _, removeData in toRemove do
            self:RemoveAsset(removeData.Type, removeData.ID, removeData.Amount, source)
        end
    end
    return true
end

-- // Equipment
function PlayerClass.GetPlayerEquipmentData(self: Class): Types.PlayerUnitData
    return self.Replica.Data.EquipmentData
end

function PlayerClass.GetEquipmentData(self: Class, equipmentId: Types.EquipmentID): Types.EquipmentData
    return self.Replica.Data.EquipmentData[equipmentId]
end

function PlayerClass.GetEquipmentName(self: Class, equipmentId: Types.EquipmentID)
    local equipmentData = self:GetEquipmentData(equipmentId)
    return equipmentData and equipmentData.Asset
end

function PlayerClass.GetEquipmentInfo(self: Class, equipmentId: Types.EquipmentID)
    local equipmentName = self:GetEquipmentName(equipmentId)
    return Information.Equipment:GetInfo(equipmentName)
end

function PlayerClass.TryScrappingEquipment(self: Class, equipmentId: Types.EquipmentID): boolean
    local equipmentData = self:GetEquipmentData(equipmentId)
    local equipmentInfo = equipmentData and self:GetEquipmentInfo(equipmentId)
    if not equipmentData or not equipmentInfo then -- all equipment scrappable??
        if equipmentInfo then
            self:SendWarning(`Cannot scrap {equipmentInfo.DisplayName}`)
        end
        return false
    end

    local hasArmoryBuilding = self:HasExpeditionBuilding("Armory")
    local armoryUpgradeLevel = hasArmoryBuilding and self:GetExpeditionBuildingUpgrade("Armory")
    local scrapSpriteChance = self:GetExpeditionUpgradeModifier({ "ScrapSpriteChance" })
    local rewards = {}

    -- Give random colored sprite when scrapping if armory building upgrade >= 3
    local coloredSprites = { "Red", "Blue", "Green", "Purple", "Yellow", "Pink" }
    if hasArmoryBuilding and armoryUpgradeLevel >= 3 then
        local chance = random:NextNumber()
        if chance <= (scrapSpriteChance / 100) then
            local sprite = coloredSprites[math.random(1, #coloredSprites)]

            table.insert(rewards, {
                Asset = "Sprite" .. sprite,
                Amount = Information.EquipmentScrapRewards.SpriteLegendary
            })
        end
    end

    table.insert(rewards, {
        Asset = "SpriteGrey",
        Amount = Information.EquipmentScrapRewards.SpriteGrey
    })

    if not self:CanReceiveRewards(rewards) then
        return
    end

    Nodes.EQUIPMENT_REMOVE:FireSelf(self.Player, equipmentId)
    self:AddRewardEntries(rewards)
    self:IncrementQuestObjective("ScrapEquipment", 1, { AssetName = equipmentData.Asset })
    return true
end

function PlayerClass.ScrapEquipments(self: Class, equipmentIds: { [string]: true })
    local scrapped = 0

    for equipmentId in equipmentIds do
        local success = self:TryScrappingEquipment(equipmentId)
        if success then
            scrapped += 1
        end
    end

    if scrapped <= 0 then
        self:SendWarning(`Unable to scrap equipment!`)
    else
        self:SendSuccess(`Successfully scrapped {scrapped}x equipment!`)
    end

    return scrapped > 0
end

-- Returns if the specified equipment stat rarity is filtered by the player
function PlayerClass.IsEquipmentStatFiltered(self: Class, statRarity: string): boolean
    local isFiltered = self:Get({ "Settings", "EquipmentStatFiltering", statRarity })
    if isFiltered == nil then
        isFiltered = Information.Settings.Default.EquipmentStatFiltering[statRarity]
    end
    return isFiltered
end

-- Returns if any of the specified equipment's stat/passive/ability rolls meet the
-- player's filters
function PlayerClass.IsEquipmentFiltered(
    self: Class,
    equipmentData: Types.EquipmentData,
    locked: { [string]: {} }
): boolean
    local equipmentInfo = Information.Equipment:GetInfo(equipmentData.Asset)
    local equipmentStats = equipmentData.Stats or {}

    for index, data in equipmentStats do
        if locked.Stats[tostring(index)] then
            continue
        end

        local typeIndex = data.Type
        local statInfo = equipmentInfo.Stats[index] or {}
        local possibleValues = statInfo.Values or {}
        local valueRange = possibleValues[typeIndex] or {}
        if not statInfo or valueRange.Min == valueRange.Max then
            continue
        end

        local rarity = Information.Equipment:GetStatRarity(data.Value)
        if self:IsEquipmentStatFiltered(rarity) then
            return true
        end
    end
    for _, key in { "Passives", "Abilities" } do
        for index, data in (equipmentData[key] or {}) do
            if locked[key][tostring(index)] then
                continue
            end

            local typeIndex = data.Type
            local possibleTypes = equipmentInfo[key][index] or {}
            local typeName = possibleTypes[typeIndex]

            local rerollableValues = Information[key]:GetRerollableValues(typeName, data.Values)
            local rarity = Information.Equipment:GetAverageRarity(rerollableValues)
            if self:IsEquipmentStatFiltered(rarity) then
                return true
            end
        end
    end
    return false
end

function PlayerClass.RerollEquipmentStats(
    self: Class,
    equipmentId: Types.EquipmentID,
    locked: { [string]: {} },
    isSkipping: boolean?
)
    if not self:Debounce("RollEquipmentStat", Information.Equipment.RerollDebounce) then
        -- Allow skipping to bypass filter cooldown, only if regular reroll cd has
        -- elapsed.
        if not isSkipping or self:GetDebounceElapsed("RollEquipmentStat") < Information.Equipment.RerollDebounce then
            return
        end
    end

    local equipmentData = self:GetEquipmentData(equipmentId)
    assert(equipmentData, `Equipment {equipmentId} not found in player's data!`)
    assert(typeof(locked) == "table", `Invalid locked {locked}`)

    local locked = {
        Stats = locked.Stats or {},
        Passives = locked.Passives or {},
        Abilities = locked.Abilities or {}
    }
    local locksUsed = Utils:GetDictLength(locked.Stats)
        + Utils:GetDictLength(locked.Passives)
        + Utils:GetDictLength(locked.Abilities)
    assert(
        self:HasSufficientAsset(Information.Equipment.LockItem, locksUsed),
        `Player {self.Player.Name} does not have enough equipment locks`
    )
    assert(
        self:HasSufficientAsset(Information.Equipment.RerollItem, 1),
        `Player {self.Player.Name} does not have enough equipment rerolls`
    )

    -- Since we allow client to spam queue reroll events, make sure queued events don't
    -- accidentally roll past filtered stat grades
    if self:IsEquipmentFiltered(equipmentData, locked) and not isSkipping then
        return
    end

    local equipmentName = self:GetEquipmentName(equipmentId)
    local rolled = {
        Stats = self:RollEquipmentStats(equipmentName, nil, equipmentData.Stats),
        Passives = self:RollEquipmentPassives(equipmentName, nil, equipmentData.Passives),
        Abilities = self:RollEquipmentAbilities(equipmentName, nil, equipmentData.Abilities)
    }

    -- Keep locked values
    for key, rolledValues in rolled do
        local lockedValues = locked[key]

        for index, rolledValue in rolledValues do
            local isLocked = lockedValues[tostring(index)]
            if isLocked then
                local oldValues = equipmentData[key] or {}
                rolledValues[index] = oldValues[index]
            end
        end
    end

    if locksUsed > 0 then
        self:RemoveItem(Information.Equipment.LockItem, locksUsed)
    end
    self:RemoveItem(Information.Equipment.RerollItem, 1)

    local rollAmount = equipmentData.RerollAmount or 0
    self:SetValues({ "EquipmentData", equipmentId }, {
        Stats = rolled.Stats,
        Passives = rolled.Passives,
        Abilities = rolled.Abilities,
        RerollAmount = rollAmount + 1
    })

    if self:IsEquipmentFiltered(equipmentData, locked) then
        self:SetDebounce("RollEquipmentStat", 2)
    end

    -- Quest Objective
    self:IncrementQuestObjective("RollEquipmentStat", 1, {
        AssetName = equipmentData.Asset,
        Locked = locksUsed > 0
    })

    return rolled
end

-- // Portals
function PlayerClass.AddPortal(self: Class, portalName: string, extraData: {}?)
    return Nodes.PORTAL_ADD:InvokeSelf(self.Player, portalName, extraData)
end
function PlayerClass.AddPortalData(self: Class, portalData: {})
    return Nodes.PORTAL_ADD_DATA:InvokeSelf(self.Player, portalData)
end
function PlayerClass.GetPortalData(self: Class, portalId: string)
    return self:Get({ "PortalData", portalId })
end
function PlayerClass.RemovePortal(self: Class, portalId: string)
    return Nodes.PORTAL_REMOVE:InvokeSelf(self.Player, portalId)
end

-- // Emotes
function PlayerClass.HasEmote(self: Class, emoteName: string): boolean
    if not self:Get({ "EmoteData", emoteName }) then
        local bannerInfo = Information.Emotes[emoteName] or {}
        return bannerInfo.Owned == true
    end
    return true
end

function PlayerClass.IsEmoteEquipped(self: Class, emoteName: string): boolean
    local equippedEmotes = self:Get({ "EquippedEmotes" }) or {}
    for slot, eName in equippedEmotes do
        if eName == emoteName then
            return slot
        end
    end
    return nil
end

function PlayerClass.GetEmoteAmount(self: Class, emoteName: string)
    return self:Get({ "EmoteData", emoteName, "Amount" }) or 0
end

function PlayerClass.AddEmote(self: Class, emoteName: string, amount: number?)
    amount = amount or 1
    local currentAmount = self:GetEmoteAmount(emoteName)
    local hasEmote = self:HasEmote(emoteName)

    if hasEmote then
        self:ReconcileSet({ "EmoteData", emoteName, "Amount" }, currentAmount + amount, 0.1)
    else
        self:SetDeferred({ "EmoteData", emoteName }, {
            Amount = amount
        }, 0.1)
    end
end

function PlayerClass.RemoveEmote(self: Class, emoteName: string, amount: number?)
    amount = amount or 1
    local currentAmount = self:GetEmoteAmount(emoteName)
    if currentAmount > amount then
        self:Set({ "EmoteData", emoteName, "Amount" }, currentAmount - amount)
    else
        self:Set({ "EmoteData", emoteName }, nil)
        self:UnequipEmoteFromEmoteID(emoteName)
    end
end

function PlayerClass.EquipEmote(self: Class, emoteName: string, emoteSlot: number)
    if not self:HasEmote(emoteName) then
        self:SendWarning(`You don't have this emote!`)
        return
    end
    if not emoteSlot or not Utils:VerifyNumber(emoteSlot, 1, 4, true) then
        self:SendWarning(`Invalid emote slot number!`)
        return
    end

    self:Set({ "EquippedEmotes", tostring(emoteSlot) }, emoteName)
end

function PlayerClass.UnequipEmoteFromSlotIndex(self: Class, emoteSlot: number)
    self:Set({ "EquippedEmotes", tostring(emoteSlot) }, nil)
    return true
end

function PlayerClass.UnequipEmoteFromEmoteID(self: Class, emoteId: string)
    local slot = self:IsEmoteEquipped(emoteId)
    if slot then
        self:UnequipEmoteFromSlotIndex(slot)
    end
end

function PlayerClass.EquipProfileEmote(self: Class, emoteName: string | nil)
    local emoteName = Utils:VerifyString(emoteName) and emoteName or nil
    if emoteName and not self:HasEmote(emoteName) then
        self:SendWarning(`You don't have this emote!`)
        return
    end

    self:Set({ "ProfileData", "EquippedEmote" }, emoteName)
end

-- // Titles
function PlayerClass.GetProfileData(self: Class)
    return self:Get({ "ProfileData" })
end

function PlayerClass.HasTitle(self: Class, titleId: string)
    return self:Get({ "TitleData", titleId }) ~= nil
end

function PlayerClass.AddTitle(self: Class, titleName: string, extraData: {}?): (string?, {}?)
    local extraData = extraData or {}
    local titleId = titleName
    local assetInfo = Information:GetAsset(titleName)

    if assetInfo and assetInfo.DeterministicId then
        -- build deterministic id
        local keys = {}
        for k in extraData do
            table.insert(keys, k)
        end
        table.sort(keys, function(a, b)
            return tostring(a) < tostring(b)
        end)

        -- turn titleId into unique key if needed ( ex: "TournamentConquerorSeason1" )
        for _, key in keys do
            local value = extraData[key]
            titleId = titleId .. `-{tostring(key)}:{tostring(value)}`
        end
    end

    if not self:HasTitle(titleId) then
        local newTitleData = TableUtils.Merge({
            Asset = titleName
        }, extraData)
        self:SetDeferred({ "TitleData", titleId }, newTitleData, 0.1)

        self:IncrementQuestObjective("ObtainAsset", 1, {
            AssetName = titleName,
            AssetType = "Title"
        })
        return titleId, newTitleData
    end
end

function PlayerClass.RemoveTitle(self: Class, titleId: string, amount: number?)
    self:Set({ "TitleData", titleId }, nil)

    local profileData = self:GetProfileData()
    if profileData.EquippedTitle == titleId then
        self:Set({ "ProfileData", "EquippedTitle" }, nil)
    end
    self:RemoveProfileTitleBadge(titleId)
end

function PlayerClass.EquipTitle(self: Class, titleId: string)
    if not self:HasTitle(titleId) then
        self:SendWarning(`You do not have this title!`)
        return
    end

    self:Set({ "ProfileData", "EquippedTitle" }, titleId)
end

function PlayerClass.UnequipTitle(self: Class)
    self:Set({ "ProfileData", "EquippedTitle" }, nil)
end

-- // Mounts
function PlayerClass.GetMountData(self: Class, mountId: string)
    local mounts = self:Get({ "MountData" }) or {}
    return mounts[mountId]
end

function PlayerClass.GetMountIdFromIndex(self: Class, slotIndex: number)
    local equippedMounts = self:Get({ "EquippedMounts" }) or {}
    for slot, mountId in equippedMounts do
        if slot == tostring(slotIndex) then
            return mountId
        end
    end
    return nil
end

function PlayerClass.IsMountEquipped(self: Class, mountId: string): boolean
    local equippedMounts = self:Get({ "EquippedMounts" }) or {}
    for slot, mId in equippedMounts do
        if mId == mountId then
            return slot
        end
    end
    return nil
end

function PlayerClass.AddMount(self: Class, mountName: string, extraData: {}?)
    local mountInfo = Information:GetAsset(mountName)
    assert(mountInfo, `Mount info not found for mount: {mountName}`)

    local mountId = Information:GenerateAssetId(mountName)
    assert(mountId, `ID was not generated for {self.Name}`)

    local newMountData = {
        -- Basic
        Asset = mountName,

        -- Misc
        ObtainedAt = os.time()
    }

    if extraData and typeof(extraData) == "table" then
        for key, value in extraData do
            if key == "Shiny" and newMountData.Shiny then
                continue
            end
            newMountData[key] = value
        end
    end

    self:Set({ "MountData", mountId }, newMountData)

    self:IncrementQuestObjective("ObtainAsset", 1, {
        AssetName = mountName,
        AssetType = "Mount"
    })
    return mountId, newMountData
end

function PlayerClass.RemoveMount(self: Class, mountId: string)
    local mountData = self:GetMountData(mountId)
    assert(mountData, `Unit {mountId} not found in player's data!`)

    self:UnequipMountFromMountID(mountId)
    self:Set({ "MountData", mountId }, nil)

    return mountId
end

function PlayerClass.EquipMount(self: Class, mountId: string, mountSlot: number)
    local mountData = self:GetMountData(mountId)
    assert(mountData, `Unit {mountId} not found in player's data!`)

    if not mountSlot or not Utils:VerifyNumber(mountSlot, 1, 4, true) then
        self:SendWarning(`Invalid mount slot number!`)
        return
    end

    self:UnequipMountFromMountID(mountId)
    self:Set({ "EquippedMounts", tostring(mountSlot) }, mountId)

    return true
end

function PlayerClass.UnequipMountFromSlotIndex(self: Class, mountSlot: number)
    self:Set({ "EquippedMounts", tostring(mountSlot) }, nil)
    return true
end

function PlayerClass.UnequipMountFromMountID(self: Class, mountId: string)
    local slot = self:IsMountEquipped(mountId)
    if slot then
        self:UnequipMountFromSlotIndex(slot)
    end
end

-- // Profile banner
function PlayerClass.GetProfileBannerAmount(self: Class, bannerName: string)
    return self:Get({ "ProfileBannerData", bannerName, "Amount" }) or 0
end

function PlayerClass.HasProfileBanner(self: Class, bannerName: string)
    if not self:Get({ "ProfileBannerData", bannerName }) then
        local bannerInfo = Information.ProfileBanners[bannerName] or {}
        return bannerInfo.Owned == true
    end
    return true
end

function PlayerClass.AddProfileBanner(self: Class, bannerName: string, amount: number?)
    local amount = amount or 1
    local currentAmount = self:GetProfileBannerAmount(bannerName)
    local hasBanner = self:HasProfileBanner(bannerName)

    if hasBanner then
        self:ReconcileSet({ "ProfileBannerData", bannerName, "Amount" }, currentAmount + amount)
    else
        self:SetDeferred({ "ProfileBannerData", bannerName }, {
            Amount = amount
        }, 0.1)
    end
end

function PlayerClass.RemoveProfileBanner(self: Class, bannerName: string, amount: number?)
    local profileData = self:GetProfileData()

    local amount = amount or 1
    local currentAmount = self:GetProfileBannerAmount(bannerName)
    if currentAmount > amount then
        self:Set({ "ProfileBannerData", bannerName, "Amount" }, currentAmount - amount)
    else
        self:Set({ "ProfileBannerData", bannerName }, nil)

        if profileData.EquippedBanner == bannerName then
            self:Set({ "ProfileData", "EquippedBanner" }, nil)
        end
    end
end

function PlayerClass.EquipProfileBanner(self: Class, bannerName: string)
    if not self:HasProfileBanner(bannerName) then
        self:SendWarning(`You do not have this banner!`)
        return
    end

    self:Set({ "ProfileData", "EquippedBanner" }, bannerName)
end

-- // Profile unit showcase
function PlayerClass.AddUnitToShowcase(self: Class, unitId: Types.UnitID, slotIndex: number)
    if not slotIndex or not Utils:VerifyNumber(slotIndex, 1, Information.MaxShowcaseSlots, true) then
        return
    end

    local unitData = self:GetUnitData(unitId)
    assert(unitData, `{self.Name} tried to equip unit that doesn't exist in inventory`)

    local showcaseData = self:Get({ "ProfileData", "UnitShowcase" }) or {}
    local isEquipped = showcaseData[tostring(slotIndex)] == unitId
    assert(not isEquipped, `Unit already equipped!`)

    self:Set({ "ProfileData", "UnitShowcase", tostring(slotIndex) }, unitId)
end

function PlayerClass.RemoveShowcaseUnit(self: Class, unitId: Types.UnitID)
    local profileData = self:GetProfileData()
    local showcaseData = profileData.UnitShowcase or {}

    local newUnitShowcase = table.clone(showcaseData)
    for slotIndex, uId in newUnitShowcase do
        if uId == unitId then
            newUnitShowcase[slotIndex] = nil
        end
    end

    self:Set({ "ProfileData", "UnitShowcase" }, newUnitShowcase)
end

function PlayerClass.RemoveShowcaseIndex(self: Class, slotIndex: number)
    local profileData = self:GetProfileData()
    local showcaseData = profileData.UnitShowcase or {}
    if not showcaseData[tostring(slotIndex)] then
        return
    end

    self:Set({ "ProfileData", "UnitShowcase", tostring(slotIndex) }, nil)
end

-- // Profile Title Badges
function PlayerClass.AddProfileTitleBadge(self: Class, titleId: Types.AssetID)
    assert(self:HasTitle(titleId), `Player {self.Name} tried to equip unowned title {titleId}`)

    local equippedTitles = self:Get({ "ProfileData", "TitleBadges" }) or {}
    assert(#equippedTitles < Information.MaxProfileTitleBadges)

    local isEquipped = table.find(equippedTitles, titleId) ~= nil
    assert(not isEquipped, `Title already equipped!`)

    self:TableInsert({ "ProfileData", "TitleBadges" }, titleId)
end

function PlayerClass.RemoveProfileTitleBadge(self: Class, titleId: Types.AssetID)
    local equippedTitles = self:Get({ "ProfileData", "TitleBadges" }) or {}
    local index = table.find(equippedTitles, titleId)
    if index then
        self:TableRemove({ "ProfileData", "TitleBadges" }, index)
    end
end

-- // Quests
function PlayerClass.GetPlayerQuestData(self: Class)
    return self:Get({ "QuestData" })
end
function PlayerClass.GetQuestCategoryData(self: Class, category: string)
    return self:Get({ "QuestData", category })
end
function PlayerClass.GetCategoryQuests(self: Class, category: string)
    return self:Get({ "QuestData", category, "Quests" }) or {}
end
function PlayerClass.GetQuestData(self: Class, category: string, quest: string)
    return self:Get({ "QuestData", category, "Quests", quest })
end

function PlayerClass.IsQuestCompleted(self: Class, category: string, quest: string)
    local questData = self:GetQuestData(category, quest) or {}
    return questData.Completed
end

function PlayerClass.HasQuest(self: Class, category: string, quest: string)
    local categoryInfo = Information.Quests:GetCategoryInfo(category) or {}
    local isDataRequired = categoryInfo.DataRequired
    local hasData = self:GetQuestData(category, quest) ~= nil

    return hasData or (not isDataRequired and Information.Quests:GetQuestInfo(category, quest) ~= nil)
end

function PlayerClass.RemoveQuest(self: Class, category: string, quest: string)
    Nodes.QUEST_REMOVE:FireSelf(self.Player, category, quest)
end

function PlayerClass.AddQuest(self: Class, category: string, quest: string, message: string?)
    Nodes.QUEST_ADD:FireSelf(self.Player, category, quest, message)
end

function PlayerClass.IncrementQuestObjective(
    self: Class,
    objectiveType: string,
    increment: number,
    questConditions: { [string]: any },
    deferTime: number?
)
    return Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(self.Player, objectiveType, increment, questConditions, deferTime)
end

function PlayerClass.RefreshQuestStateObjective(self: Class, objectiveType: string)
    return Nodes.QUEST_REFRESH_STATE_OBJECTIVE:FireSelf(self.Player, objectiveType)
end

function PlayerClass.ResetQuestCategory(self: Class, category: string)
    self:ReconcilePath({ "QuestData", category, "Quests" })
    self:Set({ "QuestData", category, "Quests" }, {})
end

-- // Maps
function PlayerClass.HasMapUnlocked(self: Class, gamemode: string, mapName: string): boolean
    local playerCompletedMaps = self:Get({ "CompletedMaps" }) or {}
    return Information.Maps:HasMapUnlocked(playerCompletedMaps, gamemode, mapName)
end

function PlayerClass.HasActUnlocked(
    self: Class,
    gamemode: string,
    mapName: string,
    actName: string,
    difficulty: string
): boolean
    local actData = Information.Maps:GetActData(gamemode, mapName, actName)
    if actData and actData.RequiresUnlock then
        if not self:Get({ "UnlockedActs", gamemode, mapName, actName }) then
            return false
        end
    end

    local playerCompletedMaps = self:Get({ "CompletedMaps" }) or {}
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode]
    local mapData = Information.Maps:GetMapData(gamemode, mapName)

    -- For skipping act progression, allow last act to be played
    if gamemodeInfo.CanSkipActProgression and mapData.ActProgression[#mapData.ActProgression] == actName then
        return true
    end

    return Information.Maps:HasActUnlocked(playerCompletedMaps, gamemode, mapName, actName, difficulty)
end

function PlayerClass.HasMapCompleted(
    self: Class,
    gamemode: string,
    mapName: string,
    actName: string,
    difficulty: string,
    extraData: { any }
): boolean
    local playerCompletedMaps = self:Get({ "CompletedMaps" }) or {}
    return Information.Maps:HasMapCompleted(playerCompletedMaps, gamemode, mapName, actName, difficulty, extraData)
end

function PlayerClass.GetMapDataPath(self: Class, queueData: Types.QueueData?): { [number]: string }
    local finalPath = TableUtils.Merge({
        Gamemode = "Any",
        MapName = "Any",
        ActName = "Any",
        Difficulty = "Any"
    }, queueData or {})

    return { "CompletedMaps", finalPath.Gamemode, finalPath.MapName, finalPath.ActName, finalPath.Difficulty }
end

-- TODO Change format for challenges
function PlayerClass.SaveMapCompletion(
    self: Class,
    queueData: Types.QueueData,
    clearData: { Time: number, Wave: number }
)
    if queueData.Gamemode and table.find(Information.Maps.IgnoreCompletionHistory, queueData.Gamemode) then
        return
    end

    if queueData.SkipActProgression then
        local mapData = Information.Maps:GetMapData(queueData.Gamemode, queueData.MapName)
        for _, actName in mapData.ActProgression do
            local newClearData = actName == queueData.ActName and clearData or {}
            self:SaveMapCompletion(TableUtils.Merge(queueData, { ActName = actName }), newClearData)
        end
        return
    end

    local mapPath = self:GetMapDataPath(queueData)
    local mapData = self:Get(mapPath) or {}

    self:ReconcilePath(mapPath)
    self:SetValues(mapPath, {
        FastestTime = clearData.Time and math.min(mapData.FastestTime or clearData.Time, clearData.Time)
            or mapData.FastestTime,
        HighestWave = clearData.Wave and math.max(mapData.HighestWave or clearData.Wave, clearData.Wave)
            or mapData.HighestWave,
        ClearCount = (mapData.ClearCount or 0) + 1
    })
end
-- old format stored just a number, return a table to fix for old data
function PlayerClass.GetLootboxPityData(self: Class, lootboxName: string, rewardAsset: string)
    local pityData = self:Get({ "LootboxData", lootboxName, "Pity", rewardAsset })
    -- do --COMPLETELY unnecessary for any new data, this should have only effected udi.
    -- can remove whenever if type(pityData) == "number" then return { Pity = pityData }
    -- end end
    return pityData or {}
end

function PlayerClass.SetLootboxPity(
    self: Class,
    lootboxName: string,
    rewardAsset: string,
    value: number,
    claimed: boolean?
)
    local pityData = self:GetLootboxPityData(lootboxName, rewardAsset)
    self:ReconcilePath({ "LootboxData", lootboxName, "Pity" })
    self:SetDeferred({ "LootboxData", lootboxName, "Pity", rewardAsset }, {
        Pity = value,
        Claimed = if claimed ~= nil then claimed else pityData.Claimed
    }, 1)
end

-- not actually using pity claimed right now, but keeping it here for later
function PlayerClass.SetLootboxPityClaimed(self: Class, lootboxName: string, rewardAsset: string, value: boolean)
    local pityData = self:GetLootboxPityData(lootboxName, rewardAsset)
    self:ReconcilePath({ "LootboxData", lootboxName, "Pity" })
    self:SetDeferred({ "LootboxData", lootboxName, "Pity", rewardAsset }, {
        Pity = pityData.Pity,
        Claimed = value
    }, 1)
end

function PlayerClass.GetPityData(self: Class, rewardEntry: Types.RewardEntry)
    local path = self:GetMapDataPath(rewardEntry)
    table.insert(path, "PityData")
    table.insert(path, rewardEntry.Asset)

    return self:Get(path) or {}
end

function PlayerClass.SetPity(self: Class, rewardEntry: Types.RewardEntry, value: number?, pool: number?)
    local path = self:GetMapDataPath(rewardEntry)
    local pityData = self:GetPityData(rewardEntry)

    table.insert(path, "PityData")
    self:ReconcilePath(path)

    table.insert(path, rewardEntry.Asset)

    local newData = {
        Pity = value or pityData.Pity,
        Pool = pool or pityData.Pool,
        Claimed = pityData.Claimed
    }
    self:SetDeferred(path, newData, 1)
end

function PlayerClass.SetPityClaimed(self: Class, rewardEntry: Types.RewardEntry, value: boolean)
    local path = self:GetMapDataPath(rewardEntry)
    local pityData = self:GetPityData(rewardEntry)

    table.insert(path, "PityData")
    self:ReconcilePath(path)

    table.insert(path, rewardEntry.Asset)

    local newData = {
        Pity = pityData.Pity,
        Pool = pityData.Pool,
        Claimed = value
    }
    self:SetDeferred(path, newData, 1)
end

function PlayerClass.AddPity(self: Class, rewardEntry: Types.RewardEntry, value: number?)
    local path = self:GetMapDataPath(rewardEntry)

    table.insert(path, "PityData")
    self:ReconcilePath(path)

    local oldPity = self:GetPityData(rewardEntry)
    local newPity = (oldPity.Pity or 0) + 1

    table.insert(path, rewardEntry.Asset)
    table.insert(path, "Pity")
    self:SetDeferred(path, newPity, 1)
end

-- // Game
function PlayerClass.SetCurrentGameId(self: Class, gameId: string?)
    local oldValue = self.CurrentGameId
    self.CurrentGameId = gameId

    if oldValue and oldValue ~= gameId then
        self.GameLeft:Fire(oldValue)
    end

    if gameId then
        self.GameJoined:Fire(gameId)
    end
end

function PlayerClass.GetCurrentGame(self: Class)
    return Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(self.Player)
end

function PlayerClass.GetCurrentHotbar(self: Class)
    return Nodes.PLAYER_GET_HOTBAR:InvokeSelf(self.Player)
end

function PlayerClass.IsUnitManagementAllowed(self: Class): boolean?
    local currentHotbar = self:GetCurrentHotbar()
    if not currentHotbar then
        return
    end

    return currentHotbar:IsUnitManagementAllowed()
end

-- // Expeditions
function PlayerClass.GetExpeditionData(self: Class): Types.ExpeditionData
    return self:Get({ "ExpeditionData" })
end

function PlayerClass.GetExpeditionBuildings(self: Class): Types.ExpeditionBuilding
    local expeditionData = self:GetExpeditionData() or {}
    return expeditionData.Buildings or {}
end

function PlayerClass.GetExpeditionBuildingData(self: Class, buildingName: string)
    local buildingData = self:GetExpeditionBuildings()
    return buildingData[buildingName]
end

function PlayerClass.HasExpeditionBuilding(self: Class, buildingName: string)
    local building = self:GetExpeditionBuildingData(buildingName)
    return building ~= nil
end

function PlayerClass.GetExpeditionBuildingUpgrade(self: Class, buildingName: string)
    local buildingData = self:GetExpeditionBuildingData(buildingName)
    return buildingData and buildingData.Upgrade or 0
end

function PlayerClass.IsUnitInExpedition(self: Class, unitId: string): boolean
    local unitData = self:GetUnitData(unitId) or {}
    return unitData.Expedition ~= nil
end

function PlayerClass.SetExpeditionBuildingData(self: Class, buildingName: string, customData: {}?)
    self:Set({ "ExpeditionData", "Buildings", buildingName }, customData or {
        Upgrade = 1
    })
end

function PlayerClass.IsUnitInTrainingGrounds(self: Class, unitId: Types.UnitID)
    return self:Get({ "ExpeditionData", "Buildings", "TrainingGrounds", "Units", unitId }) ~= nil
end

function PlayerClass.AddUnitTrainingGrounds(self: Class, unitId: Types.UnitID)
    local unitData = self:GetUnitData(unitId)
    if not unitData then
        return
    end

    if unitData.Equipped then
        self:UnequipUnit(unitId)
    end

    local upgrade = self:GetExpeditionBuildingUpgrade("TrainingGrounds")
    local upgradeInfo = Information.Expeditions:GetBuildingUpgrade("TrainingGrounds", upgrade)
    local maxUnits = upgradeInfo.MaxUnits or 0

    local currentUnits = self:Get({ "ExpeditionData", "Buildings", "TrainingGrounds", "Units" }) or {}
    assert(TableUtils.Count(currentUnits) < maxUnits, `Player {self.Name} attempted to train too many units`)

    self:Set({ "UnitData", unitId, "InTrainingGrounds" }, true)
    self:ReconcileSet({ "ExpeditionData", "Buildings", "TrainingGrounds", "Units", unitId }, os.time())
end

function PlayerClass.RemoveUnitTrainingGrounds(self: Class, unitId: Types.UnitID)
    if not self:GetUnitData(unitId) then
        return
    end

    local trainingGroundsStartTime = self:Get({ "ExpeditionData", "Buildings", "TrainingGrounds", "Units", unitId })
    if trainingGroundsStartTime and Utils:VerifyNumber(trainingGroundsStartTime) then
        local upgrade = self:GetExpeditionBuildingUpgrade("TrainingGrounds")
        local upgradeInfo = Information.Expeditions:GetBuildingUpgrade("TrainingGrounds", upgrade)
        local buildingInfo = Information.Expeditions:GetBuildingInfo("TrainingGrounds")

        local timePerTick = buildingInfo.TimePerTick
        local maxTime = buildingInfo.MaxTime
        local expRate = upgradeInfo.ExpRate
        local worthinessRate = upgradeInfo.WorthinessRate / 100

        local timeElapsed = math.min(os.time() - trainingGroundsStartTime, maxTime)
        local timeTicks = math.floor(timeElapsed / timePerTick)
        local exp = timeTicks * expRate
        local worthinessPercent = timeTicks * worthinessRate
        local worthiness = worthinessPercent * Information.StatPotential.WorthinessPerRoll

        self:AddUnitExp(unitId, exp)
        self:AddUnitWorthiness(unitId, worthiness)
    end

    self:Set({ "UnitData", unitId, "InTrainingGrounds" }, nil)
    self:ReconcileSet({ "ExpeditionData", "Buildings", "TrainingGrounds", "Units", unitId }, nil)
end

function PlayerClass.GetExpeditionUpgrades(self: Class)
    local expeditionData = self:GetExpeditionData()
    return expeditionData.Upgrades or {}
end

-- Return modifier value from expedition upgrades
function PlayerClass.GetExpeditionUpgradeModifier(self: Class, modifiers: { string }, stack: boolean): number
    local count = 0

    local upgrades = self:GetExpeditionUpgrades()
    for upgradeKey, _ in upgrades do
        local upgradeInfo = Information.Expeditions.Buildings.ResearchLab.Tree:GetUpgradeInfo(upgradeKey) or {}
        if not upgradeInfo then
            continue
        end

        for _, modifierName in modifiers do
            local mod = upgradeInfo[modifierName]
            if not mod then
                continue
            end

            -- count = stack and (count + mod) or math.max(count, mod)
            count = stack and (count + mod) or (math.abs(mod) > math.abs(count) and mod or count)
        end
    end

    return count
end

-- function PlayerClass.GetProjects(self: Class): Types.ExpeditionProjects local
-- expeditionData = self:GetExpeditionData() return expeditionData.Projects or {} end

-- function PlayerClass.GetActiveProject(self: Class): string? local projects =
-- self:GetProjects() for projectName, projectData in projects do if projectData.Active ==
-- true then return projectName end end end

function PlayerClass.GetExpeditionQuestExp(self: Class)
    return self:Get({ "ExpeditionData", "Buildings", "QuestBoard", "Exp" }) or 0
end

function PlayerClass.GetExpeditionQuestMilestone(self: Class)
    return self:Get({ "ExpeditionData", "Buildings", "QuestBoard", "Milestone" }) or 0
end

function PlayerClass.AddExpeditionQuestExp(self: Class, amount: number)
    local maxMilestone = Information.Expeditions.Milestones.MilestoneMaxLevel
    local currentMilestone = math.min(self:GetExpeditionQuestMilestone(), maxMilestone)
    local currentExp = self:GetExpeditionQuestExp() or 0
    local remainingExp = currentExp + amount

    while currentMilestone < maxMilestone do
        local expNeeded = Information.Expeditions:GetQuestMaxExp(currentMilestone)
        if expNeeded <= 0 or remainingExp < expNeeded then
            break
        end
        remainingExp -= expNeeded
        currentMilestone += 1
    end
    if currentMilestone >= maxMilestone then
        remainingExp = 0
    end
    self:SetExpeditionQuestExp(remainingExp)
    self:SetExpeditionQuestMilestone(currentMilestone)
end

function PlayerClass.SetExpeditionQuestExp(self: Class, exp: number)
    self:Set({ "ExpeditionData", "Buildings", "QuestBoard", "Exp" }, exp)
end

function PlayerClass.SetExpeditionQuestMilestone(self: Class, milestone: number)
    self:Set({ "ExpeditionData", "Buildings", "QuestBoard", "Milestone" }, milestone)
end

-- // Index
function PlayerClass.AddToIndex(
    self: Class,
    indexType: "Unit" | "Enemy" | "Equipment",
    itemName: string,
    extraData: { Shiny: boolean? }?
): { Obtained: boolean, Claimed: boolean }?
    return Nodes.INDEX_ADD:InvokeSelf(self.Player, indexType, itemName, extraData)
end

function PlayerClass.HasIndex(
    self: Class,
    indexType: "Unit" | "Enemy" | "Equipment",
    itemName: string,
    extraData: { Shiny: boolean? }?
): { Obtained: boolean, Claimed: boolean }?
    return Nodes.INDEX_GET:InvokeSelf(self.Player, indexType, itemName, extraData)
end

-- // Counter Tracking
function PlayerClass.GetCounterTracker(self: Class, key: string): { Count: number, LastReset: number }
    return self:Get({ "TrackCounter", key })
end

-- Clear expired tracking keys
function PlayerClass.UpdateCounterTrackers(self: Class)
    local trackers = self:Get({ "TrackCounter" }) or {}
    local currentTime = os.time()

    for key, trackingData in trackers do
        if not trackingData.ExpiresAt or currentTime >= trackingData.ExpiresAt then
            self:Set({ "TrackCounter", key }, nil)
            continue
        end
    end
end

function PlayerClass.RemoveCounterTracker(self: Class, key: string, amount: number?)
    local trackingData = self:GetCounterTracker(key)
    if not trackingData then
        return
    end

    trackingData.Count = amount
    if not amount then
        self:Set({ "TrackCounter", key }, nil)
    else
        self:Set({ "TrackCounter", key }, trackingData)
    end
end

-- Track a counter of something for a duration
function PlayerClass.AddCounterTracker(self: Class, key: string, resetInterval: number, amount: number): number
    local amount = amount or 1
    local trackingData = self:GetCounterTracker(key)
    local currentTime = os.time()
    local lastResetTime = currentTime - currentTime % resetInterval

    if not trackingData or not trackingData.ExpiresAt or lastResetTime >= trackingData.ExpiresAt then
        trackingData = {
            Count = 0,
            ExpiresAt = lastResetTime + resetInterval
        }
    end

    trackingData.Count += amount
    self:Set({ "TrackCounter", key }, trackingData)
    return trackingData.Count
end

-- Check if reached the count limit for the duration since being tracked
function PlayerClass.ReachedCounterTracker(self: Class, key: string, limit: number): boolean
    local trackingData = self:GetCounterTracker(key)
    if not trackingData or not trackingData.ExpiresAt then
        return false
    end

    if os.time() >= trackingData.ExpiresAt then
        return false
    end
    return trackingData.Count >= limit
end

-- // Settings
function PlayerClass.GetSettingValue(self: Class, setting: string)
    local dataValue = self:Get({ "Settings", setting })
    if dataValue == nil then
        dataValue = Information.Settings.Default[setting]
    end
    return dataValue
end

function PlayerClass.SetSettingValue(self: Class, setting: string, newValue: any): boolean?
    if not self:Debounce(`ChangeSetting`, 0.2) then
        self:SendWarning("Please wait before doing that again!")
        return
    end

    if not ArgumentGuard.Check({ setting, newValue }) then
        self:SendWarning("T-T")
        return
    end

    local currentValue = self:Get({ "Settings", setting })
    local defaultValue = Information.Settings.Default[setting]
    local verification = Information.Settings.Verification[setting]

    if currentValue == nil then
        currentValue = defaultValue
    end
    assert(currentValue ~= nil, `Player {self.Name} tried changing a non-existent setting {setting}`)
    assert(typeof(newValue) == typeof(currentValue), `Player {self.Name} sent an invalid value {newValue}`)
    assert(not verification or verification(newValue), `Player {self.Name} sent an invalid value {newValue}`)

    if newValue == defaultValue then
        self:Set({ "Settings", setting }, nil)
        Nodes.PLAYER_SETTING_CHANGED:Fire(self.Player, setting, nil)
    elseif newValue ~= currentValue then
        self:Set({ "Settings", setting }, newValue)
        Nodes.PLAYER_SETTING_CHANGED:Fire(self.Player, setting, newValue)
    end
    return true
end

-- Toggles the specified unit's in-game VFX visibility, saved to player data
function PlayerClass.ToggleUnitVFXVisibility(self: Class, unitName: string, isDisabled: boolean?)
    local unitInfo = Information.Units[unitName]
    assert(unitInfo, `invalid unitName {unitName}`)
    assert(typeof(isDisabled) == "boolean" or isDisabled == nil, `invalid isDisabled {isDisabled}`)

    if isDisabled == nil then
        isDisabled = not self:Get({ "Settings", "DisabledVFX", unitName })
    end

    if isDisabled then
        self:Set({ "Settings", "DisabledVFX", unitName }, isDisabled)
    else
        self:Set({ "Settings", "DisabledVFX", unitName }, nil)
    end

    local action = if isDisabled then "Disabled" else "Enabled"
    local displayName = unitInfo.DisplayName or unitName
    self:SendMessage(`{action} attack VFX for {displayName}!`)
end

-- Returns whether the specified unit's in-game VFX visibility is enabled
function PlayerClass.IsUnitVFXVisible(self: Class, unitName: unknown)
    local disabledVFX = self:Get({ "Settings", "DisabledVFX" })
    return not UnitUtils:IsUnitVFXDisabled(disabledVFX, unitName :: string)
end

-- // AFK Chamber
function PlayerClass.IsInAFKChamber(self: Class): boolean
    return self:SessionGet({ "AFKChamber" }) ~= nil
end

-- // Pre-Release / Early Access
function PlayerClass.HasGameAccess(self: Class): (boolean?, string?)
    if Information:HasMinimumGroupRank(self.Player, Information.RoleRanks.Manager) then
        return true
    end

    -- // Pre-Release
    local isFullAccess = Nodes.PRE_RELEASE_IS_FULL_ACCESS:InvokeSelf()
    if isFullAccess == nil then
        warn("PreRelease Event EndTime not loaded yet!")
        return
    end

    local isEarlyAccessPlus = Nodes.PRE_RELEASE_IS_EARLY_ACCESS_PLUS:InvokeSelf()
    if isEarlyAccessPlus == nil then
        warn("PreRelease Event EarlyAccessPlusTime not loaded yet!")
        return
    end

    local isEarlyAccess = Nodes.PRE_RELEASE_IS_EARLY_ACCESS:InvokeSelf()
    if isEarlyAccess == nil then
        warn("PreRelease Event EarlyAccessTime not loaded yet!")
        return
    end

    if not isFullAccess then
        if not isEarlyAccessPlus then
            return false, "EarlyAccessPlusLocked"
        end

        local hasEarlyAccessPlus = self:HasTitle("EarlyAccessPlusTitle")
            or Information:HasMinimumGroupRank(self.Player, Information.RoleRanks.Tester)
        if hasEarlyAccessPlus then
            return true
        end

        if not isEarlyAccess then
            return false, "NoEarlyAccessPlus"
        end

        local hasEarlyAccess = self:HasTitle("EarlyAccessTitle")
        if not hasEarlyAccess then
            return false, "NoEarlyAccess"
        end
    end
    return true
end

function PlayerClass.Destroy(self: Class)
    playerClasses[self.Player] = nil
    self.Maid:Destroy()
    self.SessionReplica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

Players.PlayerRemoving:Connect(function(player: Player)
    local playerClass = playerClasses[player]
    if playerClass then
        playerClass:Destroy()
        playerClasses[player] = nil
    end
end)

return PlayerClass
