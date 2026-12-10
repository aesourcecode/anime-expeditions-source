local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MessagingService = require(ServerStorage.Modules.CloudServices).MessagingService
local MemoryStoreService = require(ServerStorage.Modules.CloudServices).MemoryStoreService
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local ExternalStoreService = require(ServerStorage.Modules.ExternalStoreService)
local Helper = require(script.Helper)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ProfileStore = require("@game/ServerStorage/Modules/ApplicationProfileStore")
local TableUtil = require(ReplicatedStorage.Shared.Utils.Table)
local Utils = require(ReplicatedStorage.Shared.Utils)

local GuildClass = require(script.GuildClass)
local ActiveSessions = {} :: { [string]: GuildClass.Class }

local VERSION = "0.0" -- This resets all guild datastores.
local LOCK_TTL, MEMSTORE_TTL = 3, 10
local SEENOPS_TTL = 4 * 60 * 60
local SEENOPS_CAP = 64
local INVITE_DURATION = 60
local MAX_ANNOUNCEMENTS = 15
local MEMBERSHIP_MEM_TTL = 40 * 60 -- Offline membership cache
local NEGATIVE_TTL = 15 * 60
local NO_GUILD = ""
local ActiveLocks = {}
local PendingMutations = {} :: {
    [string]: {
        {
            mutate: (GuildClass.GuildData) -> (boolean, string?),
            resultBox: {}
        }
    }
}

local globalDataStoreLock = false

local GuildStore = ProfileStore.New("Guilds" .. VERSION, {})
local MembershipStore = ProfileStore.New("GuildMembership" .. VERSION, {})
local GuildNameStore = ProfileStore.New("GuildNames" .. VERSION, {})

local LockMap = MemoryStoreService:GetSortedMap("GuildSessionLock" .. VERSION)
local MembershipIndex = MemoryStoreService:GetSortedMap("UserGuildIndex" .. VERSION)

local PublishDebounce = {}
local PendingVersion = {}
local Subscriptions = {}
local LastSeenVersion = {}
local GuildCache = {}
local MembershipInflight = {}
local MembershipOpInFlight = {}
local NegativeCheckedAt = {}

local MembershipWritePending = {}
local MembershipWriteBusy = {}

local GuildService = {}
GuildService.UserGuilds = {}

local function failPendingMutations(guildId: string, reason: string)
    local batched = PendingMutations[guildId]
    PendingMutations[guildId] = nil

    if not batched then
        return
    end

    for _, entry in batched do
        entry.resultBox.Ok = false
        entry.resultBox.Reason = reason
        entry.resultBox.Done = true
    end
end

function GuildService.GetGuildTemplate()
    return {
        Name = "",
        Motto = "",
        Image = "",
        ColorPalette = {},
        ColoredImage = true,

        Members = {},
        GoldVault = 0,
        TotalGoldDonated = 0,

        Level = 1,
        Exp = 0,
        TotalExp = 0,
        Stats = {},

        Announcements = {},

        PurchasedProducts = {},
        ExtraMemberSlots = 0,

        LeaderboardEnabled = true,

        Disbanded = false,
        NameKey = nil,
        Version = 1,
        SeenOps = {}
    }
end

function GuildService.GetMemberTemplate(role: string?)
    return {
        Role = role or "Member",
        Level = 1,
        Exp = 0,
        DonatedGold = 0
    }
end

local function acquireDatastoreTurn()
    while globalDataStoreLock do
        task.wait(0.05)
    end

    globalDataStoreLock = true
end

local function releaseDatastoreTurn()
    globalDataStoreLock = false
end

local function setMembershipIndex(userId: number, guildId: string?)
    MembershipWritePending[userId] = guildId or NO_GUILD
    if MembershipWriteBusy[userId] then
        return
    end
    MembershipWriteBusy[userId] = true

    while MembershipWritePending[userId] ~= nil do
        local value = MembershipWritePending[userId]
        MembershipWritePending[userId] = nil

        for attempt = 1, 3 do
            local ok, err = pcall(function()
                MembershipIndex:SetAsync("u:" .. userId, value, MEMBERSHIP_MEM_TTL + math.random(-60 * 5, 60 * 5))
            end)
            if ok then
                break
            end
            if attempt == 3 then
                warn(`[GuildService] Membership index write failed for {userId}: {err}`)
            end
            task.wait(0.1 * attempt)
            if MembershipWritePending[userId] ~= nil then
                break
            end
        end
    end
    MembershipWriteBusy[userId] = nil
end

local function resolveMembership(userId: number): string?
    if Information.GuildDisabled then
        return
    end

    if MembershipInflight[userId] then
        table.insert(MembershipInflight[userId], coroutine.running())
        return coroutine.yield()
    end
    MembershipInflight[userId] = {}

    local guildId
    local ok, memHit = pcall(function()
        return MembershipIndex:GetAsync("u:" .. userId)
    end)
    if ok and memHit ~= nil then
        guildId = memHit ~= NO_GUILD and memHit or nil
    else
        local profile = MembershipStore:GetAsync("u:" .. userId)
        guildId = profile and profile.Data.GuildId or nil
        task.spawn(setMembershipIndex, userId, guildId)
    end

    local waiters = MembershipInflight[userId]
    MembershipInflight[userId] = nil
    for _, thread in waiters do
        task.spawn(thread, guildId)
    end
    return guildId
end

-- Cleanup tracking of guild updates that were pushed across servers
function GuildService.CleanupSeenOps(guildData: GuildClass.GuildData)
    guildData.SeenOps = guildData.SeenOps or {}
    local now = os.time()

    local entries = {}
    for opId, timeStamp in guildData.SeenOps do
        local n = tonumber(timeStamp) or 0
        if n > 0 and (now - n) <= SEENOPS_TTL then
            table.insert(entries, { opId, n })
        end
    end

    table.sort(entries, function(a, b)
        if a[2] ~= b[2] then
            return a[2] < b[2]
        end
        return a[1] < b[1]
    end)
    local keep = {}
    local start = math.max(#entries - SEENOPS_CAP + 1, 1)
    for i = start, #entries do
        local id, t = entries[i][1], entries[i][2]
        keep[id] = t
    end
    guildData.SeenOps = keep
end

function GuildService.CacheGuildData(guildId: string, guildData: GuildClass.GuildData)
    if not guildData then
        return
    end
    local currentVersion = tonumber(guildData.Version) or 0
    GuildCache[guildId] = {
        guildData = guildData,
        version = currentVersion,
        fetchedAt = os.clock()
    }
    LastSeenVersion[guildId] = math.max(LastSeenVersion[guildId] or 0, currentVersion)
end

function GuildService.AcquireLock(key: string, timeout: number?): string?
    local token = HttpService:GenerateGUID(false)
    local deadline = os.clock() + (timeout or 5)

    while os.clock() < deadline do
        local ok, newVal = pcall(function()
            return LockMap:UpdateAsync(key, function(old)
                local now = os.time()
                if old and old.token and old.expires and old.expires > now then
                    return old
                end
                return { expires = now + LOCK_TTL, token = token }
            end, MEMSTORE_TTL)
        end)
        if ok and newVal and newVal.token == token then
            return token
        end
        task.wait(0.075 + math.random() * 0.05)
    end
    return nil
end

function GuildService.ReleaseLock(key: string, token: string?)
    for _ = 1, 5 do
        local ok = pcall(function()
            LockMap:UpdateAsync(key, function(old)
                if old and old.token == token then
                    return nil
                end
                return old
            end, MEMSTORE_TTL)
        end)
        if ok then
            return
        end
        task.wait(0.1)
    end
end

-- Publish guild data cross server to replicate changes
function GuildService.PublishVersion(guildId: string, v: number)
    PendingVersion[guildId] = math.max(PendingVersion[guildId] or 0, v)
    if PublishDebounce[guildId] then
        return
    end
    PublishDebounce[guildId] = true
    task.delay(0.25, function()
        local latest = PendingVersion[guildId]
        PublishDebounce[guildId] = nil
        PendingVersion[guildId] = nil
        if latest then
            pcall(function()
                MessagingService:PublishAsync("guild:" .. guildId, { v = latest })
            end)
        end
    end)
end

-- Quick references that player is in guild / how many players are in a guild function
-- GuildService.AddPlayerToGuildIndex(player: Player, guildId: string) if not guildId then
-- return end local data = GuildService.GetGuildData(guildId) if not data then return end

--  local session = ActiveSessions[guildId] if not session then session = GuildClass.new({
--  GuildId = guildId, Data = data }) ActiveSessions[guildId] = session end
--  session:AddPlayer(player) end

-- Quick references that player is in guild / how many players are in a guild
function GuildService.AddPlayerToGuildIndex(player: Player, guildId: string)
    if not guildId then
        return
    end

    local session = ActiveSessions[guildId]

    if session then
        session:AddPlayer(player)
        return
    end

    local data = GuildService.GetGuildData(guildId)
    if not data then
        return
    end

    session = GuildClass.new({ GuildId = guildId, Data = data })
    ActiveSessions[guildId] = session
    session:AddPlayer(player)
end

-- Remove player references & possibly cleanup guild reference if not needed
function GuildService.RemovePlayerFromGuildIndex(player: Player, guildId: string)
    if not guildId then
        return
    end
    local session = ActiveSessions[guildId]
    if not session then
        return
    end

    session:RemovePlayer(player)

    if session:IsEmpty() then
        session:Destroy()
        ActiveSessions[guildId] = nil
        if Subscriptions[guildId] then
            Subscriptions[guildId]:Disconnect()
            Subscriptions[guildId] = nil
        end
        LastSeenVersion[guildId] = nil
        PendingVersion[guildId] = nil
        PublishDebounce[guildId] = nil
        GuildCache[guildId] = nil
    end
end

function GuildService.GetGuildData(guildId: string): GuildClass.GuildData?
    if not guildId then
        return
    end
    if GuildCache[guildId] then
        return GuildCache[guildId].guildData
    end

    local profile = GuildStore:GetAsync("guild:" .. guildId)
    if not profile or not profile.Data then
        return
    end

    GuildService.CacheGuildData(guildId, profile.Data)
    return profile.Data
end

function GuildService.GetGuildIdFromName(normalizedName: string): string?
    local profile = GuildNameStore:GetAsync(normalizedName)
    if not profile or not profile.Data then
        return nil
    end
    return profile.Data.GuildId
end

function GuildService.NormalizeGuildName(name: string): string
    name = tostring(name or ""):lower()
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

-- Subscribe guild to changes made across any server
function GuildService.ConnectGuild(guildId: string)
    if Subscriptions[guildId] then
        return
    end

    if not GuildCache[guildId] then
        local profile = GuildStore:GetAsync("guild:" .. guildId)
        if profile and profile.Data then
            GuildService.CacheGuildData(guildId, profile.Data)
        end
    end

    local ok, conn = pcall(function()
        return MessagingService:SubscribeAsync("guild:" .. guildId, function(msg)
            -- msg.Data = { v = version }
            local v = msg and msg.Data and msg.Data.v
            if not v or not tonumber(v) then
                return
            end

            local last = LastSeenVersion[guildId] or 0
            if v <= last then
                return
            end
            LastSeenVersion[guildId] = v

            local profile = GuildStore:GetAsync("guild:" .. guildId)
            if not profile then
                return
            end

            GuildService.CacheGuildData(guildId, profile.Data)

            local session = ActiveSessions[guildId]
            if session then
                local newValues = GuildClass.GetReplicaData(guildId, profile.Data)
                for key, newVal in newValues do
                    local oldVal = session.Replica.Data[key]
                    if typeof(newVal) == "table" then
                        if not TableUtil.DeepCompare(oldVal, newVal) then
                            session.Replica:Set({ key }, newVal)
                        end
                    elseif oldVal ~= newVal then
                        session.Replica:Set({ key }, newVal)
                    end
                end
                for player in session.Players do
                    GuildService.Push(player, profile.Data, nil, guildId)
                end
            end
        end)
    end)

    if ok and conn then
        Subscriptions[guildId] = conn
    end
end

-- Update & mutate guilds data, and push changes globally
function GuildService.UpdateGuild(guildId: string, mutate: (GuildClass.GuildData) -> (boolean, string?))
    if ActiveLocks[guildId] then
        local resultBox = {}
        PendingMutations[guildId] = PendingMutations[guildId] or {}
        table.insert(PendingMutations[guildId], { mutate = mutate, resultBox = resultBox })

        while resultBox.Done == nil do
            task.wait()
        end

        return resultBox.Ok, resultBox.Reason
    end

    ActiveLocks[guildId] = true

    local finalOk, finalWhy = false, nil

    local success, err = pcall(function()
        local lockKey = "guild:" .. guildId
        local token = GuildService.AcquireLock(lockKey, 5)
        if not token then
            ActiveLocks[guildId] = nil
            failPendingMutations(guildId, "Busy")
            return false, "Busy"
        end

        acquireDatastoreTurn()
        local profile
        local canRequest = Utils:RetryDatastoreRequest(nil, {
            RequestType = Enum.DataStoreRequestType.UpdateAsync,
            MaxWait = 10
        })
        local profile = canRequest and GuildStore:StartSessionAsync("guild:" .. guildId) or nil
        releaseDatastoreTurn()

        if not profile then
            ActiveLocks[guildId] = nil
            GuildService.ReleaseLock(lockKey, token)
            failPendingMutations(guildId, "Failed")

            return false, "Failed"
        end

        local data = profile.Data
        data.Version = data.Version or 1

        if data.Disbanded then
            ActiveLocks[guildId] = nil
            profile:EndSession()
            GuildService.ReleaseLock(lockKey, token)
            GuildCache[guildId] = nil

            failPendingMutations(guildId, "Disbanded")

            finalOk, finalWhy = false, "Disbanded"

            return
        end

        local mutateOk, ok, why = pcall(mutate, data)
        if not mutateOk then
            ok, why = false, tostring(ok)
        end

        local batched = PendingMutations[guildId]
        PendingMutations[guildId] = nil

        local anySucceeded = ok

        if batched then
            for _, entry in batched do
                local batchMutateOk, batchOk, batchWhy = pcall(entry.mutate, data)
                if not batchMutateOk then
                    batchOk, batchWhy = false, tostring(batchOk)
                end

                entry.resultBox.Ok = batchOk
                entry.resultBox.Reason = batchWhy
                entry.resultBox.Done = true

                if batchOk then
                    anySucceeded = true
                end
            end
        end

        if not anySucceeded then
            ActiveLocks[guildId] = nil
            profile:EndSession()
            GuildService.ReleaseLock(lockKey, token)

            finalOk, finalWhy = ok, why or "Mutation Failed"
            return
        end

        data.Version += 1
        if (data.Version % 10) == 0 then
            GuildService.CleanupSeenOps(data)
        end

        -- profile:Save()
        GuildService.CacheGuildData(guildId, data)

        local session = ActiveSessions[guildId]
        if session then
            local newValues = GuildClass.GetReplicaData(guildId, data)
            for key, newVal in newValues do
                local oldVal = session.Replica.Data[key]
                if typeof(newVal) == "table" then
                    if not TableUtil.DeepCompare(oldVal, newVal) then
                        session.Replica:Set({ key }, newVal)
                    end
                elseif oldVal ~= newVal then
                    session.Replica:Set({ key }, newVal)
                end
            end

            for player in session.Players do
                GuildService.SetPlayerGuildInfo(player, data)
            end
        end

        local v = data.Version
        acquireDatastoreTurn()
        Utils:RetryDatastoreRequest(function()
            profile:EndSession()
        end, { RequestType = Enum.DataStoreRequestType.UpdateAsync, MaxWait = 10, MaxRepeats = 3 })
        releaseDatastoreTurn()

        GuildService.ReleaseLock(lockKey, token)
        GuildService.PublishVersion(guildId, v)

        task.spawn(function()
            ExternalStoreService:Set(`guild:{guildId}`, {
                Name = data.Name,
                Image = data.Image,
                Level = data.Level,
                LeaderboardEnabled = data.LeaderboardEnabled
            }, { expire = 60 * 60 * 24 * 2 })
        end)

        if ok then
            finalOk, finalWhy = true, why
        else
            finalOk, finalWhy = false, why or "Mutation Failed"
        end

        -- finalOk = true
    end)

    if not success then
        warn(`UpdateGuild error for guildId: {guildId}, error: {err}`)

        local batched = PendingMutations[guildId]
        PendingMutations[guildId] = nil

        if batched then
            for _, entry in batched do
                entry.resultBox.Ok = false
                entry.resultBox.Reason = "Error"
                entry.resultBox.Done = true
            end
        end

        finalOk, finalWhy = false, "Error"
    end

    ActiveLocks[guildId] = nil

    return finalOk, finalWhy
end

-- function GuildService.UpdateGuild(guildId: string, mutate: (GuildClass.GuildData) ->
-- (boolean, string?)) if ActiveLocks[guildId] then return false, "Busy" end
-- ActiveLocks[guildId] = true

--  local lockKey = "guild:" .. guildId local token = GuildService.AcquireLock(lockKey, 5)
--  if not token then ActiveLocks[guildId] = nil return false, "Busy" end

--  local profile = GuildStore:StartSessionAsync("guild:" .. guildId) if not profile then
--  ActiveLocks[guildId] = nil GuildService.ReleaseLock(lockKey, token) return false,
--  "Failed" end

--  local data = profile.Data data.Version = data.Version or 1 if data.Disbanded then
--  ActiveLocks[guildId] = nil profile:EndSession() GuildService.ReleaseLock(lockKey,
--  token) GuildCache[guildId] = nil return false, "Disbanded" end

--  local ok, why = mutate(data) if not ok then ActiveLocks[guildId] = nil
--  profile:EndSession() GuildService.ReleaseLock(lockKey, token) return false, why or
--  "Mutation Failed" end

--  data.Version += 1 if (data.Version % 10) == 0 then GuildService.CleanupSeenOps(data)
--  end -- profile:Save() GuildService.CacheGuildData(guildId, data)

--  local session = ActiveSessions[guildId] if session then local newValues =
--  GuildClass.GetReplicaData(guildId, data) for key, newVal in newValues do local oldVal =
--  session.Replica.Data[key] if typeof(newVal) == "table" then if not
--  TableUtil.DeepCompare(oldVal, newVal) then session.Replica:Set({key}, newVal) end
--  elseif oldVal ~= newVal then session.Replica:Set({key}, newVal) end end

--      for player in session.Players do
--          GuildService.SetPlayerGuildInfo(player, data)
--      end
--  end

--  local v = data.Version profile:EndSession() GuildService.ReleaseLock(lockKey, token)
--  GuildService.PublishVersion(guildId, v)

--  task.spawn(function() ExternalStoreService:Set(`guild:{guildId}`, { Name = data.Name,
--  Image = data.Image, Level = data.Level, LeaderboardEnabled = data.LeaderboardEnabled,
--  }, { expire = 60 * 60 * 24 * 7 }) end)

--  ActiveLocks[guildId] = nil return true end

function GuildService.Push(player: Player, profileData: {}?, forcedNoGuild: boolean?, guildId: string?)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass.Replica or not next(playerClass) then
        return
    end

    local guildId = guildId or GuildService.GetPlayerGuild(player.UserId)
    if forcedNoGuild or not guildId then
        playerClass.Replica:Set({ "Guild" }, nil)
        return
    end

    local data = profileData or GuildService.GetGuildData(guildId)
    if not data then
        local profile = GuildStore:GetAsync("guild:" .. guildId)
        if not profile then
            playerClass.Replica:Set({ "Guild" }, nil)
            return
        end
        data = profile.Data
    end

    local memberData = data.Members[tostring(player.UserId)]
    if not memberData then
        -- Not actually a member anymore (e.g. kicked on another server) — clean up
        -- instead of pushing stale data
        GuildService.RemovePlayerFromGuildIndex(player, guildId)
        task.spawn(GuildService.SetPlayerGuild, player.UserId, nil)
        playerClass.Replica:Set({ "Guild" }, nil)
        return
    end

    GuildService.AddPlayerToGuildIndex(player, guildId)

    local current = playerClass.Replica.Data.Guild
    local isNewGuild = not current or current.Id ~= guildId
    local replicaData = GuildClass.GetReplicaData(guildId, data)
    replicaData.Role = memberData and memberData.Role or "Member"

    if isNewGuild then
        replicaData.Id = guildId
        playerClass.Replica:Set({ "Guild" }, replicaData)
    else
        for key, newVal in replicaData do
            local oldVal = current[key]
            if typeof(newVal) == "table" then
                if not TableUtil.DeepCompare(oldVal, newVal) then
                    playerClass.Replica:Set({ "Guild", key }, newVal)
                end
            elseif oldVal ~= newVal then
                playerClass.Replica:Set({ "Guild", key }, newVal)
            end
        end
    end
end

-- Guild util/extra functions

-- Returns maximum amount of members a guild can have
function GuildService.GetMaxMembers(guildData: GuildClass.GuildData)
    local defaultMemberSlots = Information.GuildInfo.DefaultMemberSlots
    local interval = Information.GuildInfo.MemberSlotsPerLevelInterval
    local gain = Information.GuildInfo.MemberSlotsPerLevelGain
    local extraMemberSlots = guildData.ExtraMemberSlots or 0
    local level = guildData.Level or 1
    return defaultMemberSlots + (math.floor(level / interval) * gain) + extraMemberSlots
end

function GuildService.SetStat(player: Player, stat: string, value: number, clientOpId: string?)
    stat = tostring(stat)
    if typeof(value) ~= "number" or not Utils:VerifyNumber(value) then
        return false, "Value must be a number"
    end

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local opId = clientOpId or ("setstat:%d:%s:%s:%s"):format(player.UserId, guildId, stat, tostring(value))
    local finalValue
    local ok, reason = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local playerGuildData = guildData.Members[tostring(player.UserId)]
        if not playerGuildData then
            return false, "Player is not in the guild"
        end

        guildData.SeenOps = guildData.SeenOps or {}
        if guildData.SeenOps[opId] then
            return true
        end

        guildData.Stats = guildData.Stats or {}
        guildData.Stats[stat] = value
        guildData.SeenOps[opId] = os.time()
        finalValue = value

        return true
    end)

    if not ok then
        return false, reason
    end

    if finalValue then
        local leaderboardName = "Guild" .. stat
        Nodes.LEADERBOARD_UPDATE:FireSelf(leaderboardName, tostring(guildId), finalValue)
    end
end

function GuildService.AddStat(player: Player, stat: string, value: number, clientOpId: string?) -- dont rapid fire, throttle
    stat = tostring(stat)
    if typeof(value) ~= "number" or not Utils:VerifyNumber(value) then
        return false, "Value must be a number"
    end

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local opId = clientOpId or ("addstat:%d:%s:%s:%s"):format(player.UserId, guildId, stat, tostring(value))
    local finalValue
    local ok, reason = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local playerGuildData = guildData.Members[tostring(player.UserId)]
        if not playerGuildData then
            return false, "Player is not in the guild"
        end

        guildData.SeenOps = guildData.SeenOps or {}
        if guildData.SeenOps[opId] then
            return true
        end

        guildData.Stats = guildData.Stats or {}
        guildData.Stats[stat] = guildData.Stats[stat] and guildData.Stats[stat] + value or value
        guildData.SeenOps[opId] = os.time()
        finalValue = guildData.Stats[stat]

        return true
    end)

    if not ok then
        return false, reason
    end

    if finalValue then
        local leaderboardName = "Guild" .. stat
        Nodes.LEADERBOARD_UPDATE:FireSelf(leaderboardName, tostring(guildId), finalValue)
    end
end

-- Add either guild exp, or exp to the player
function GuildService.AddExp(player: Player, guildExp: number?, memberExp: number?)
    if not guildExp and not memberExp then
        return false, "No exp provided"
    end
    if guildExp and (typeof(guildExp) ~= "number" or not Utils:VerifyNumber(guildExp)) then
        return false, "Guild exp must be a number"
    end
    if memberExp and (typeof(memberExp) ~= "number" or not Utils:VerifyNumber(memberExp)) then
        return false, "Member exp must be a number"
    end

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local opId = ("addexp:%d:%s:%s:%s"):format(
        player.UserId,
        guildId,
        tostring(guildExp or 0),
        tostring(memberExp or 0)
    )
    local finalValue

    local ok, reason = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local memberData = guildData.Members[tostring(player.UserId)]
        if not memberData then
            return false, "Player is not in the guild"
        end

        guildData.SeenOps = guildData.SeenOps or {}
        if guildData.SeenOps[opId] then
            return true
        end

        if guildExp then
            local maxLevel = Information.GuildInfo.LevelData.MaxLevel
            local currentLevel = guildData.Level or 1
            if currentLevel < maxLevel then
                local newExp = Information.GuildInfo.LevelData:ClampEXP((guildData.Exp or 0) + guildExp)
                local newLevel = math.min(Information.GuildInfo.LevelData:GetLevel(newExp), maxLevel)

                if newLevel >= maxLevel then
                    newExp = Information.GuildInfo.LevelData:GetTotalLevelEXP(maxLevel)
                end

                guildData.Exp = newExp
                guildData.Level = newLevel
                guildData.TotalExp = (guildData.TotalExp or 0) + guildExp
                finalValue = guildData.TotalExp
            end
        end

        if memberExp then
            local newMemberExp = Information.PlayerLevelInfo:ClampEXP((memberData.Exp or 0) + memberExp)
            memberData.Exp = newMemberExp
            memberData.Level = Information.PlayerLevelInfo:GetLevel(newMemberExp)
        end

        guildData.SeenOps[opId] = os.time()
        return true
    end)

    if not ok then
        return false, reason
    end

    if finalValue then
        Nodes.LEADERBOARD_UPDATE:FireSelf("GuildExp", tostring(guildId), finalValue)
    end

    return true
end

-- Guild Actions

function GuildService.SetRole(player: Player, targetUserId: number, newRole: string)
    newRole = tostring(newRole)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    if not table.find(Information.GuildInfo.Roles, newRole) then
        return false, "Invalid role"
    end

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    if player.UserId == targetUserId and newRole ~= "Owner" then
        return false, "Can't change your rank"
    end

    local success, name = pcall(function()
        return Players:GetNameFromUserIdAsync(targetUserId)
    end)

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local playerGuildData = guildData.Members[tostring(player.UserId)]
        local targetGuildData = guildData.Members[tostring(targetUserId)]
        if not playerGuildData then
            return false, "You are not a member of this guild"
        end
        if not targetGuildData then
            return false, "Target is not a member of this guild"
        end

        if playerGuildData.Role ~= "Owner" then
            return false, "Only the owner can change ranks in the guild"
        end

        if newRole == "Owner" then -- transfer ownership, remove if not wanted
            playerGuildData.Role = "Officer"
            targetGuildData.Role = "Owner"
        else
            targetGuildData.Role = newRole
        end

        return true
    end)
    if not ok then
        return false, err
    end

    if success then
        playerClass:SendSuccess(`You promoted {name} to {newRole}!`)
    end
    return true
end

function GuildService.Invite(player: Player, targetUsername: number)
    if player.Name == targetUsername then
        return false, "Can't invite yourself"
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    local guildData = GuildService.GetGuildData(guildId)
    if not guildId or not guildData then
        return false, "No guild found"
    end

    local playerGuildData = guildData.Members[tostring(player.UserId)]
    if not playerGuildData then
        return false, "You are not a member of this guild"
    end

    local role = playerGuildData.Role or "Member"
    local rolePermissions = Information.GuildInfo.RolePermissions[role] or {}
    if role ~= "Owner" and not rolePermissions.CanInvite then
        return false, "You don't have permission!"
    end

    local targetPlayer: Player = Players:FindFirstChild(targetUsername)
    local targetPlayerClass = PlayerClasses[targetPlayer]
    if not targetPlayerClass then
        return false, "That player is not in this server!"
    end

    local targetUserId = targetPlayer.UserId
    if guildData.Members[tostring(targetUserId)] then
        return false, "Player is already a member of the guild"
    end

    local pendingInvites = targetPlayerClass:SessionGet({ "PendingGuildInvites" }) or {}
    local guildInvite = pendingInvites[guildId]
    if guildInvite then
        if guildInvite.ExpiresAt > os.time() then
            return false, "This player is already invited!"
        end
        GuildService.ClearPendingInvite(targetPlayer, guildId)
    end

    local targetGuildId = targetPlayerClass:Get({ "GuildId" })
    if targetGuildId then
        return false, "Player is already in a guild"
    end

    targetPlayerClass:SessionReconcileSet({ "PendingGuildInvites", guildId }, {
        GuildId = guildId,
        Name = guildData.Name,
        Image = guildData.Image,
        Motto = guildData.Motto,
        Level = guildData.Level,
        From = player.UserId,
        ExpiresAt = os.time() + INVITE_DURATION
    })
    task.delay(INVITE_DURATION, function()
        GuildService.ClearPendingInvite(targetPlayer, guildId)
    end)

    playerClass:SendSuccess(`You invited {targetUsername} to the guild!`)
    targetPlayerClass:SendMessage(`You have been invited to [{guildData.Name}] by {player.Name}!`)

    return true
end

function GuildService.ClearPendingInvite(player: Player, guildId: string)
    local playerClass = PlayerClasses[player]
    if playerClass then
        playerClass:SessionReconcileSet({ "PendingGuildInvites", guildId }, nil)
    end
end

function GuildService.AcceptInvite(player: Player, guildId: string)
    guildId = tostring(guildId)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    -- local targetGuildId = playerClass:Get({"GuildId"}) if targetGuildId then return
    -- false, "Already in a guild" end
    local existingGuildId = playerClass:Get({ "GuildId" })
    if existingGuildId then
        local existingGuildData = GuildService.GetGuildData(existingGuildId)
        if
            existingGuildData
            and not existingGuildData.Disbanded
            and existingGuildData.Members[tostring(player.UserId)]
        then
            return false, "Already in a guild"
        end

        -- Stale membership flag pointing at a disbanded/left guild — self-heal instead of
        -- blocking
        task.spawn(GuildService.SetPlayerGuild, player.UserId, nil)
        GuildService.UserGuilds[player.UserId] = false
        NegativeCheckedAt[player.UserId] = os.clock()
    end

    if (playerClass:GetPlayerLevel() or 0) < Information.GuildInfo.JoinLevelRequirement then
        return false, `You must be Level {Information.GuildInfo.JoinLevelRequirement} to join a guild!`
    end

    local pendingInvites = playerClass:SessionGet({ "PendingGuildInvites" }) or {}
    local inviteData = pendingInvites[guildId]

    if not inviteData then
        return false, "No invite"
    end
    if inviteData.ExpiresAt <= os.time() then
        GuildService.ClearPendingInvite(player, guildId)
        return false, "Invite expired"
    end

    local userId = player.UserId
    if MembershipOpInFlight[userId] then
        return false, `Already processing a guild action`
    end
    MembershipOpInFlight[userId] = true

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        if guildData.Disbanded then
            return false, "This guild disbanded"
        end
        if guildData.Members[tostring(player.UserId)] then
            return true
        end

        local maxMembers = GuildService.GetMaxMembers(guildData)
        local count = 0
        for _, _ in guildData.Members do
            count += 1
        end
        if count >= maxMembers then
            return false, "Guild has reached maximum members"
        end

        guildData.Members[tostring(player.UserId)] = GuildService.GetMemberTemplate()
        return true
    end)

    if not ok then
        MembershipOpInFlight[userId] = nil
        return false, err
    end

    GuildService.ClearPendingInvite(player, guildId)
    playerClass:SendSuccess(`You accepted the guild invite!`)

    GuildService.SetPlayerGuild(player.UserId, guildId)
    GuildService.Push(player)
    GuildService.ConnectGuild(guildId)
    MembershipOpInFlight[userId] = nil
    return true
end

function GuildService.DeclineInvite(player: Player, guildId: string)
    guildId = tostring(guildId)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    playerClass:SessionSet({ "PendingGuildInvites", guildId }, nil)
    GuildService.ClearPendingInvite(player, guildId)
    return true
end

function GuildService.Kick(player: Player, targetUserId: number)
    if player.UserId == targetUserId then
        return false, "Can't kick yourself"
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local playerGuildData = guildData.Members[tostring(player.UserId)]
        local targetGuildData = guildData.Members[tostring(targetUserId)]
        if not playerGuildData then
            return false, "You are not a member of this guild"
        end
        if not targetGuildData then
            return false, "Target is not a member of this guild"
        end

        local playerRoleIndex = table.find(Information.GuildInfo.Roles, playerGuildData.Role)
        local targetRoleIndex = table.find(Information.GuildInfo.Roles, targetGuildData.Role)
        if not playerRoleIndex or not targetRoleIndex or playerRoleIndex <= targetRoleIndex then
            return false, "Can't kick this player"
        end

        guildData.Members[tostring(targetUserId)] = nil
        return true
    end)

    if not ok then
        return false, err
    end

    local success, name = pcall(function()
        return Players:GetNameFromUserIdAsync(targetUserId)
    end)
    if success then
        playerClass:SendSuccess(`You kicked {name} from the guild!`)
    end

    local targetPlayer = Players:GetPlayerByUserId(targetUserId)
    if targetPlayer then
        GuildService.RemovePlayerFromGuildIndex(targetPlayer, guildId)
        GuildService.Push(targetPlayer, nil, true)
    end
    GuildService.SetPlayerGuild(targetUserId, nil)

    return true
end

function GuildService.AddAnnouncement(player: Player, message: string)
    message = tostring(message or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if message == "" then
        return false, "Message cannot be empty"
    end

    -- hard cap length
    if #message > Information.GuildInfo.MaximumAnnouncementLength then
        message = string.sub(message, 1, Information.GuildInfo.MaximumAnnouncementLength)
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local guildData = GuildService.GetGuildData(guildId)
    if not guildData then
        return false, "No guild data"
    end

    local playerGuildData = guildData.Members[tostring(player.UserId)]
    if not playerGuildData then
        return false, "You are not a member of this guild"
    end

    local role = playerGuildData.Role or "Member"
    local rolePermissions = Information.GuildInfo.RolePermissions[role] or {}
    if role ~= "Owner" and not rolePermissions.CanAnnounce then
        return false, "You don't have permission to post announcements"
    end

    -- Verify message passes filters
    if Nodes.TEXT_ISFILTERED:InvokeSelf(player, message) then
        return false, "Your announcement has been filtered!"
    end

    local announcementId = HttpService:GenerateGUID(false)
    local opId = "announce:" .. announcementId

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        -- re-check membership on fresh data
        local freshMember = guildData.Members[tostring(player.UserId)]
        if not freshMember then
            return false, "You are not a member of this guild"
        end

        guildData.SeenOps = guildData.SeenOps or {}
        if guildData.SeenOps[opId] then
            return true
        end

        guildData.Announcements = guildData.Announcements or {}

        table.insert(guildData.Announcements, {
            Id = announcementId,
            Message = message,
            AuthorId = player.UserId,
            CreatedAt = os.time()
        })

        -- clear oldest if over cap
        while #guildData.Announcements > MAX_ANNOUNCEMENTS do
            table.remove(guildData.Announcements, 1)
        end

        guildData.SeenOps[opId] = os.time()
        return true
    end)

    if not ok then
        return false, err
    end

    playerClass:SendSuccess("Guild announcement posted!")
    return true
end

function GuildService.DonateGold(player: Player, amount: number)
    amount = math.floor(tonumber(amount) or 0)
    if not Utils:VerifyNumber(amount) or amount < Information.GuildInfo.MinimumDonationAmount then
        return false, `Invalid amount, minimum donation is {Information.GuildInfo.MinimumDonationAmount} Gold`
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    -- Take the gold first, refund if the mutation fails
    local removed = playerClass:TryRemoveItem("Gold", amount, { SourceType = "GuildDonate" })
    if not removed then
        return false, "You do not have enough gold"
    end

    local totalDonatedGold
    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local member = guildData.Members[tostring(player.UserId)]
        if not member then
            return false, "You are not a member of this guild"
        end

        guildData.GoldVault = (guildData.GoldVault or 0) + amount
        guildData.TotalGoldDonated = (guildData.TotalGoldDonated or 0) + amount
        member.DonatedGold = (member.DonatedGold or 0) + amount
        totalDonatedGold = guildData.TotalGoldDonated

        return true
    end)

    if not ok then
        -- refund on failure
        playerClass:AddItem("Gold", amount)
        return false, err or "Failed to donate"
    end

    if totalDonatedGold then
        Nodes.LEADERBOARD_UPDATE:FireSelf("GuildGoldDonated", tostring(guildId), totalDonatedGold)
    end

    playerClass:SendSuccess(`You donated {amount} gold to the guild!`)
    return true
end

function GuildService.PinAnnouncement(player: Player, announcementId: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local guildData = GuildService.GetGuildData(guildId)
    if not guildData then
        return false, "No guild data"
    end

    local playerGuildData = guildData.Members[tostring(player.UserId)]
    if not playerGuildData then
        return false, "You are not a member of this guild"
    end

    local role = playerGuildData.Role or "Member"
    local rolePermissions = Information.GuildInfo.RolePermissions[role] or {}
    if role ~= "Owner" and not rolePermissions.CanManageAnnouncements then
        return false, "You don't have permission to pin announcements"
    end

    local found = false
    for _, ann in guildData.Announcements do
        if ann.Id == announcementId then
            found = true
            break
        end
    end
    if not found then
        return false, "Unable to find announcement"
    end

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local freshMember = guildData.Members[tostring(player.UserId)]
        if not freshMember then
            return false, "You are not a member of this guild"
        end

        guildData.Announcements = guildData.Announcements or {}
        local foundAnn
        for _, ann in guildData.Announcements do
            if ann.Id == announcementId then
                foundAnn = ann
                break
            end
        end
        if not foundAnn then
            return false, "Announcement not found"
        end

        if foundAnn.PinnedAt ~= nil then
            foundAnn.PinnedAt = nil
        else
            foundAnn.PinnedAt = os.time()
        end

        return true
    end)

    if not ok then
        return false, err
    end

    playerClass:SendSuccess("Pinned guild announcement.")

    return true
end

function GuildService.RemoveAnnouncement(player: Player, announcementId: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local guildData = GuildService.GetGuildData(guildId)
    if not guildData then
        return false, "No guild data"
    end

    local playerGuildData = guildData.Members[tostring(player.UserId)]
    if not playerGuildData then
        return false, "You are not a member of this guild"
    end

    local role = playerGuildData.Role or "Member"
    local rolePermissions = Information.GuildInfo.RolePermissions[role] or {}
    if role ~= "Owner" and not rolePermissions.CanManageAnnouncements then
        return false, "You don't have permission to remove announcements"
    end

    local found = false
    for _, ann in guildData.Announcements do
        if ann.Id == announcementId then
            found = true
            break
        end
    end
    if not found then
        return false, "Unable to find announcement"
    end

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local freshMember = guildData.Members[tostring(player.UserId)]
        if not freshMember then
            return false, "You are not a member of this guild"
        end

        guildData.Announcements = guildData.Announcements or {}

        local foundIndex
        for index, ann in guildData.Announcements do
            if ann.Id == announcementId then
                foundIndex = index
                break
            end
        end
        if foundIndex then
            table.remove(guildData.Announcements, foundIndex)
        else
            return false, "Announcement not found"
        end

        return true
    end)

    if not ok then
        return false, err
    end

    playerClass:SendSuccess("Removed guild announcement.")

    return true
end

function GuildService.EditGuildColor(player: Player, guildData: GuildClass.GuildData, hexColor: string)
    local isValid = Helper.IsValidHex(hexColor)
    if not isValid then
        return false, "Invalid color"
    end

    guildData.ColorPalette = guildData.ColorPalette or {}
    guildData.ColorPalette.Primary = hexColor

    return true
end

function GuildService.EditGuildName(player: Player, guildData: GuildClass.GuildData, name: string)
    if guildData.RenameLocked then
        return false, "This guild renaming ability has been locked."
    end

    local ok, err = Helper.VerifyName(player, name)
    if not ok then
        return false, err
    end

    guildData.Name = name
    guildData.NameKey = GuildService.NormalizeGuildName(name)

    return true
end

function GuildService.EditGuildMotto(player: Player, guildData: GuildClass.GuildData, motto: string)
    local ok, err = Helper.VerifyMotto(player, motto)
    if not ok then
        return false, err
    end

    guildData.Motto = motto

    return true
end

function GuildService.EditGuildIcon(player: Player, guildData: GuildClass.GuildData, image: string, isColored: boolean)
    local ok, err = Helper.VerifyImage(player, image)
    if not ok then
        return false, err
    end
    local ok, err = Helper.VerifyColoredImage(nil, isColored)
    if not ok then
        return false, err
    end

    guildData.Image = image
    guildData.ColoredImage = isColored

    return true
end

function GuildService.AddMemberSlot(player: Player, guildData: GuildClass.GuildData)
    guildData.ExtraMemberSlots = (guildData.ExtraMemberSlots or 0) + 1
    return true
end

function GuildService.IsProductPurchasable(productId: string, guildData: GuildClass.GuildData)
    local productInfo = Information.GuildInfo:GetProductInfo(productId) or {}
    local stock = productInfo.Stock

    if stock then
        local purchasedProducts = guildData.PurchasedProducts or {}
        local purchaseCount = purchasedProducts[productId] or 0
        return purchaseCount < stock
    end
    return true
end

function GuildService.BuyProduct(player: Player, productId: string, ...)
    local args = { ... }

    productId = tostring(productId or "")
    if productId == "" then
        return false, "Invalid product"
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return false, "No guild found"
    end

    local productInfo = Information.GuildInfo:GetProductInfo(productId)
    if not productInfo then
        return false, "Invalid product"
    end

    local cachedData = GuildService.GetGuildData(guildId)
    if not cachedData then
        return false, "No guild data"
    end

    local price = Information.GuildInfo:GetProductPrice(productId, cachedData) or 0
    if price <= 0 then
        return false, "Invalid product price"
    end

    if not GuildService.IsProductPurchasable(productId, cachedData) then
        return false, "Product not purchaseable"
    end

    -- Reserve guild name if editing guild name
    local currentNameKey = cachedData.NameKey or GuildService.NormalizeGuildName(cachedData.Name or "")
    if productId == "EditGuildName" then
        local newName = args[1]
        local okName, nameErr = Helper.VerifyName(player, newName)
        if not okName then
            return false, nameErr
        end

        local normalizedNew = GuildService.NormalizeGuildName(newName)
        if normalizedNew == "" or normalizedNew == currentNameKey then
            return false, `Invalid guild name`
        end

        local isReserved, reservedErr = GuildService.ReserveGuildName(normalizedNew, guildId)
        if not isReserved then
            return false, `This guild name is already taken`
        end
    end

    if productId == "EditGuildMotto" then
        local newMotto = args[1]
        local ok, err = Helper.VerifyMotto(player, newMotto)
        if not ok then
            return false, err
        end
    end

    local opId = ("buyproduct:%d:%s:%s"):format(player.UserId, guildId, productId)
    local oldNameKey
    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local member = guildData.Members[tostring(player.UserId)]
        if not member then
            return false, "You are not a member of this guild"
        end

        local role = member.Role or "Member"
        local rolePermissions = Information.GuildInfo.RolePermissions[role] or {}
        if role ~= "Owner" and not rolePermissions.CanBuy then
            return false, "You don't have permission to spend guild funds"
        end

        if not GuildService.IsProductPurchasable(productId, guildData) then
            return false, "Product not purchaseable"
        end

        guildData.SeenOps = guildData.SeenOps or {}
        if guildData.SeenOps[opId] then
            return true
        end

        local productFunction = GuildService[productId]
        if not productFunction then
            return false, "Invalid product"
        end

        guildData.GoldVault = guildData.GoldVault or 0
        if guildData.GoldVault < price then
            return false, "Not enough guild gold"
        end

        -- Deduct from guild vault
        guildData.GoldVault -= price

        -- Track purchases
        guildData.PurchasedProducts = guildData.PurchasedProducts or {}
        guildData.PurchasedProducts[productId] = (guildData.PurchasedProducts[productId] or 0) + 1

        oldNameKey = guildData.NameKey or GuildService.NormalizeGuildName(guildData.Name or "")

        -- Product callback
        local ok, err = productFunction(player, guildData, table.unpack(args))
        if not ok then
            return ok, err
        end

        return true
    end)

    if not ok then
        -- Release name since failed
        if productId == "EditGuildName" then
            local newName = args[1]
            local normalizedNew = GuildService.NormalizeGuildName(newName)
            GuildService.ReleaseGuildName(normalizedNew, guildId)
        end
        return false, err
    end

    -- Release old guild name if it doesnt match
    if productId == "EditGuildName" then
        local newName = args[1]
        local normalizedNew = GuildService.NormalizeGuildName(newName)
        if oldNameKey and oldNameKey ~= normalizedNew then
            GuildService.ReleaseGuildName(oldNameKey, guildId)
        end
    end

    local productInfo = Information.GuildInfo:GetProductInfo(productId)
    if productInfo then
        playerClass:SendSuccess(`Your guild purchased {productInfo.DisplayName}!`)
    else
        playerClass:SendSuccess("Your guild purchase was successful!")
    end

    return true
end

-- Guild creation/disbanding management
function GuildService.ReserveGuildName(normalizedName: string, guildId: string)
    if normalizedName == "" then
        return false, "Invalid name"
    end

    local lockKey = normalizedName
    local token = GuildService.AcquireLock(lockKey, 5)
    if not token then
        return false, "Busy"
    end

    local success, errMsg = false, nil

    local profile = GuildNameStore:StartSessionAsync(normalizedName)
    if not profile then
        GuildService.ReleaseLock(lockKey, token)
        return false, "Name index busy"
    end

    profile.Data = profile.Data or {}
    local existingGuildId = profile.Data.GuildId

    if existingGuildId then
        -- Check if that guild is still a live (non-disbanded) guild
        local guildProfile = GuildStore:GetAsync("guild:" .. existingGuildId)
        if guildProfile and guildProfile.Data and not guildProfile.Data.Disbanded then
            -- still in use, name is taken
            success = false
            errMsg = "This guild name is already taken"
        else
            -- guild is gone or disbanded, safe to reclaim this name
            profile.Data.GuildId = guildId
            -- profile:Save()
            success = true
        end
    else
        -- free name, reserve it
        profile.Data.GuildId = guildId
        -- profile:Save()
        success = true
    end

    profile:EndSession()
    GuildService.ReleaseLock(lockKey, token)

    if not success then
        return false, errMsg or "Failed to reserve name"
    end

    return true
end

function GuildService.ReleaseGuildName(normalizedName: string, guildId: string)
    if not normalizedName or normalizedName == "" then
        return false, "Invalid name"
    end

    local lockKey = normalizedName
    local token = GuildService.AcquireLock(lockKey, 5)
    if not token then
        return false, "Busy"
    end

    local profile = GuildNameStore:StartSessionAsync(normalizedName)
    if profile then
        profile.Data = profile.Data or {}
        -- only clear if it still points at this guild, in case something else re-used the
        -- name in the meantime
        if profile.Data.GuildId == guildId then
            profile.Data.GuildId = nil
            -- profile:Save()
        end
        profile:EndSession()
    end

    GuildService.ReleaseLock(lockKey, token)
    return true
end

function GuildService.AddGuildMember(userId: number, guildId: string)
    local opId = ("add:%d:%s"):format(userId, guildId)
    return GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        guildData.SeenOps = guildData.SeenOps or {}
        if guildData.SeenOps[opId] then
            return true
        end
        guildData.Members[tostring(userId)] = guildData.Members[tostring(userId)] or GuildService.GetMemberTemplate()
        guildData.SeenOps[opId] = os.time()
        return true
    end)
end

function GuildService.GetPlayerGuild(userId: number)
    local memo = GuildService.UserGuilds[userId]
    if memo ~= nil then
        if memo then
            return memo, GuildCache[memo] and GuildCache[memo].guildData
        end
        if (os.clock() - (NegativeCheckedAt[userId] or 0)) < NEGATIVE_TTL then
            return
        end
        GuildService.UserGuilds[userId] = nil
    end

    local player = Players:GetPlayerByUserId(userId)
    local playerClass = player and PlayerClasses[player]
    local guildId = playerClass and playerClass:Get({ "GuildId" })

    if not player and not guildId then
        guildId = resolveMembership(userId)
    end

    if not guildId then
        GuildService.UserGuilds[userId] = false
        NegativeCheckedAt[userId] = os.clock()
        return
    end

    GuildService.UserGuilds[userId] = guildId
    return guildId, GuildCache[guildId] and GuildCache[guildId].guildData
end

function GuildService.GetPublicGuildData(guildId: string)
    local data = GuildService.GetGuildData(guildId)
    if not data then
        return nil
    end

    return {
        Name = data.Name,
        Motto = data.Motto,
        Level = data.Level,
        Image = data.Image,
        ColoredImage = data.ColoredImage,
        Color = data.ColorPalette.Primary
    }
end

function GuildService.GetPublicGuildDataFromUserId(userId: number)
    local player = Players:GetPlayerByUserId(userId)
    if player then
        return GuildService.GetPlayerGuildInfo(player)
    end

    local guildId = GuildService.GetPlayerGuild(userId)
    return guildId and GuildService.GetPublicGuildData(guildId)
end

function GuildService.SetPlayerGuildInfo(player: Player, guildData: GuildClass.GuildData?)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass.Replica or not next(playerClass) then
        return
    end

    if not guildData then
        playerClass:Set({ "GuildInfo" }, nil)
        return
    end

    playerClass:Set({ "GuildInfo" }, {
        Name = guildData.Name,
        Image = guildData.Image,
        Motto = guildData.Motto,
        Color = guildData.ColorPalette and guildData.ColorPalette.Primary,
        ColoredImage = guildData.ColoredImage,
        Level = guildData.Level
    })
end

function GuildService.GetPlayerGuildInfo(player: Player): {}?
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass.Replica or not next(playerClass) then
        return
    end

    local guildInfo = playerClass:Get({ "GuildInfo" })
    return guildInfo
end

function GuildService.SetPlayerGuild(userId: number, guildId: string?)
    if Information.GuildDisabled then
        return
    end

    local player = Players:GetPlayerByUserId(userId)
    local playerClass = PlayerClasses[player]

    local oldGuild = GuildService.UserGuilds[userId]
    if player and oldGuild and oldGuild ~= guildId then
        GuildService.RemovePlayerFromGuildIndex(player, oldGuild)
    end

    GuildService.UserGuilds[userId] = guildId or false
    if not guildId then
        NegativeCheckedAt[userId] = os.clock()
    end

    if player then
        GuildService.AddPlayerToGuildIndex(player, guildId)
    end
    if playerClass then
        playerClass:SessionSet({ "PendingGuildInvites" }, {})
        playerClass:Set({ "GuildId" }, guildId)
        GuildService.SetPlayerGuildInfo(player, guildId and GuildService.GetGuildData(guildId))
    end

    local profile = MembershipStore:StartSessionAsync("u:" .. userId)
    if not profile then
        return
    end
    profile.Data.GuildId = guildId
    -- profile:Save()
    profile:EndSession()
    task.spawn(setMembershipIndex, userId, guildId)
end

function GuildService.CreateGuild(player: Player, guildInfo: {})
    assert(guildInfo and guildInfo.Name, `Guild info was not assigned`)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    if playerClass:GetPlayerLevel() < Information.GuildInfo.CreationLevelRequirement then
        playerClass:SendWarning(`You must be Level {Information.GuildInfo.CreationLevelRequirement} to create a guild!`)
        return
    end

    local existingGuildId = GuildService.GetPlayerGuild(player.UserId)
    if existingGuildId then
        local existingGuildData = GuildService.GetGuildData(existingGuildId)
        if
            existingGuildData
            and not existingGuildData.Disbanded
            and existingGuildData.Members[tostring(player.UserId)]
        then
            playerClass:SendWarning(`You're already in a guild!`)
            return
        end

        -- Stale membership flag pointing at a disbanded/left guild — self-heal instead of
        -- blocking
        task.spawn(GuildService.SetPlayerGuild, player.UserId, nil)
        GuildService.UserGuilds[player.UserId] = false
        NegativeCheckedAt[player.UserId] = os.clock()
    end

    local userId = player.UserId
    if MembershipOpInFlight[userId] then
        playerClass:SendWarning(`Already processing a guild action`)
        return
    end
    MembershipOpInFlight[userId] = true

    local success, reason = Helper.VerifyName(player, guildInfo.Name)
    if not success then
        MembershipOpInFlight[userId] = nil
        playerClass:SendWarning(reason == "Filtered" and `Guild name is inappropriate!` or `Guild name is too long!`)
        return
    end

    local normalizedName = GuildService.NormalizeGuildName(guildInfo.Name)
    if normalizedName == "" then
        MembershipOpInFlight[userId] = nil
        playerClass:SendWarning(`Invalid guild name`)
        return
    end

    local guildId = string.format("%d-%d", player.UserId, os.time())

    local isReserved, reserveErr = GuildService.ReserveGuildName(normalizedName, guildId)
    if not isReserved then
        MembershipOpInFlight[userId] = nil
        playerClass:SendWarning(reserveErr or `This guild name is already taken!`)
        return
    end

    local hasBought =
        playerClass:TryRemoveItem(Information.GuildInfo.CostToCreateCurrency, Information.GuildInfo.CostToCreate)
    if not hasBought then
        MembershipOpInFlight[userId] = nil
        playerClass:SendWarning(`You do not have enough to buy a guild!`)
        GuildService.ReleaseGuildName(normalizedName, guildId)
        return
    end

    local guildData = Helper.GetGuildCreationData(player, GuildService.GetGuildTemplate(), guildInfo)
    local profile = GuildStore:StartSessionAsync("guild:" .. guildId)
    if not profile or not guildData then
        MembershipOpInFlight[userId] = nil
        playerClass:AddItem(Information.GuildInfo.CostToCreateCurrency, Information.GuildInfo.CostToCreate)
        GuildService.ReleaseGuildName(normalizedName, guildId)
        return
    end

    playerClass:SendSuccess(`You created a guild!`)

    guildData.Members[tostring(player.UserId)] = GuildService.GetMemberTemplate("Owner")
    guildData.NameKey = normalizedName

    profile.Data = guildData
    GuildService.CacheGuildData(guildId, guildData)

    -- profile:Save()
    profile:EndSession()

    GuildService.SetPlayerGuild(player.UserId, guildId)
    GuildService.Push(player)
    GuildService.ConnectGuild(guildId)

    task.spawn(function()
        ExternalStoreService:Set(`guild:{guildId}`, {
            Name = guildData.Name,
            Image = guildData.Image,
            Level = guildData.Level,
            LeaderboardEnabled = guildData.LeaderboardEnabled
        }, { expire = 60 * 60 * 24 * 2 })
    end)

    MembershipOpInFlight[userId] = nil
    return true
end

function GuildService.LeaveGuild(player: Player)
    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return
    end

    local userId = player.UserId
    if MembershipOpInFlight[userId] then
        PlayerClasses[player]:SendWarning(`Already processing a guild action`)
        return
    end
    MembershipOpInFlight[userId] = true

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local playerGuildData = guildData.Members[tostring(player.UserId)]
        if not playerGuildData then
            return true
        end -- Already not a member, so just return true..
        if playerGuildData.Role == "Owner" then
            return false, "Owner must disband or transfer"
        end
        guildData.Members[tostring(player.UserId)] = nil
        return true
    end)
    if not ok and err ~= "Disbanded" then
        MembershipOpInFlight[userId] = nil
        PlayerClasses[player]:SendWarning(tostring(err))
        return
    end

    GuildService.SetPlayerGuild(player.UserId, nil)
    GuildService.Push(player, nil, true)
    MembershipOpInFlight[userId] = nil
    return true
end

function GuildService.Disband(player: Player)
    local guildId = GuildService.GetPlayerGuild(player.UserId)
    if not guildId then
        return
    end

    local userId = player.UserId
    if MembershipOpInFlight[userId] then
        PlayerClasses[player]:SendWarning(`Already processing a guild action`)
        return
    end
    MembershipOpInFlight[userId] = true

    local memberIds = {}
    local oldNameKey

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData: GuildClass.GuildData)
        local playerGuildData = guildData.Members[tostring(player.UserId)]
        if not playerGuildData then
            return false, "Not a member of guild"
        end
        if playerGuildData.Role ~= "Owner" then
            return false, "Must be owner to disband"
        end

        oldNameKey = guildData.NameKey or GuildService.NormalizeGuildName(guildData.Name)

        for uid, _ in guildData.Members do
            table.insert(memberIds, tonumber(uid))
        end
        table.clear(guildData.Members)

        guildData.Disbanded = true
        guildData.Name = guildData.Name .. " [DISBANDED]"
        return true
    end)
    if not ok then
        MembershipOpInFlight[userId] = nil
        PlayerClasses[player]:SendWarning(tostring(err))
        return
    end

    if oldNameKey then
        GuildService.ReleaseGuildName(oldNameKey, guildId)
    end

    for _, uid in memberIds do
        GuildService.SetPlayerGuild(uid, nil)
        if Players:GetPlayerByUserId(uid) then
            GuildService.Push(Players:GetPlayerByUserId(uid), nil, true)
        end
    end

    MembershipOpInFlight[userId] = nil
    return true
end

return GuildService
