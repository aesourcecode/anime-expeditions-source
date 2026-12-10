local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ProfileStore = require("@game/ServerStorage/Modules/ApplicationProfileStore")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
const ReplicaUtils = require("@game/ReplicatedStorage/Shared/ReplicaUtils")
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local ServerScriptService = game:GetService("ServerScriptService")
local DefaultData = require(script.DefaultData)
local FixedAscensionRepair = require(script.FixedAscensionRepair)
local ShenronMountRecovery = require(script.ShenronMountRecovery)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

-- BEGIN removable FirstMatchGuide playtest profile
local FirstMatchGuideAccess = require(ReplicatedStorage.FirstMatchGuidePlaytest.Access)
-- END removable FirstMatchGuide playtest profile

local TABLE_SPLITTER = "."
local DATASTORE_ID = "VERSION_000010"
-- VERSION_00006: All versions below this contain corrupted challenge clear history data
-- VERSION_00007: Corrupted team data VERSION_00008: Before non nda testing VERSION_00009:
-- Pre AFK chamber

local playerProfileStore = ProfileStore.New(DATASTORE_ID, DefaultData)
local playerProfileClassToken = ReplicaServer.Token("PlayerData")
local playerStorage = {}

Nodes.PLAYER_REPLICA_LOADED:IgnoreClient()

local function getProfileParams(player: Player)
    local profileParams = {}

    profileParams.Cancel = function()
        return player.Parent ~= Players
    end

    return profileParams
end

function removeProfile(player)
    local storage = playerStorage[player]
    playerStorage[player] = nil

    player:SetAttribute("PlayerRemoving", true)

    if PlayerClasses[player] then
        local success, result = pcall(function()
            PlayerClasses[player]:Destroy()
        end)
        if not success then
            warn(result)
        end

        PlayerClasses[player] = nil
    end

    if storage then
        if storage.Replica then
            storage.Replica:Destroy()
        end

        if storage.Profile then
            storage.Profile:EndSession()
        end
    end
end

local function mergeHighestNumber(existing: number?, value: any): number?
    if type(value) ~= "number" then
        return existing
    end
    if type(existing) == "number" then
        return math.max(existing, value)
    end
    return value
end

local function loadProfile(player: Player)
    local profileParams = getProfileParams(player)
    local userId = player.UserId
    local profileKey = tostring(userId)

    -- Disposable profiles are opt-in Studio demo data, never production guide data.
    local sessionStore = FirstMatchGuideAccess.SelectProfileStore(playerProfileStore, player)
    local profile = sessionStore:StartSessionAsync(profileKey, profileParams)
    if not profile then
        player:Kick(`Failed to load profile. Please rejoin`)
        return
    end

    profile:AddUserId(userId)
    profile:Reconcile()

    local repairSuccess, repairResult = pcall(ShenronMountRecovery.Apply, profile.Data)
    if not repairSuccess then
        warn(`Shenron mount recovery failed for {userId}; will retry on the next profile load: {repairResult}`)
    end
    local ascensionRepairSuccess, ascensionRepairResult = pcall(FixedAscensionRepair.Apply, profile.Data)
    if not ascensionRepairSuccess then
        warn(`Fixed ascension repair failed for {userId}; will retry on the next profile load: {ascensionRepairResult}`)
    end
    if FirstMatchGuideAccess.IsAllowed(player) then
        profile.Data.NewPlayer = false
        player:SetAttribute("FirstMatchGuideMockProfile", true)
    end

    profile.OnSessionEnd:Connect(function()
        removeProfile(player)
        player:Kick("Session end. Please rejoin!")
    end)

    if player:IsDescendantOf(Players) then
        local dataReplica = ReplicaServer.New({
            Token = playerProfileClassToken,
            Data = profile.Data,
            WriteLib = ReplicatedStorage.ReplicaWriteLib
        })

        playerStorage[player] = {
            Profile = profile,
            Replica = dataReplica
        }

        profile:MessageHandler(function(message: Types.DataMessageParams, processed)
            if message.Type == "SetPlayerData" then
                for _, path in message.Paths do
                    const dataPath, value = path[1], path[2]
                    -- Legacy item messages can outlive the item record. Reconcile only
                    -- their exact amount path, and never create ancestors for deletions.
                    const isItemPath = dataPath[1] == "ItemData" and type(dataPath[2]) == "string"
                    const isItemAmount = isItemPath and #dataPath == 3 and dataPath[3] == "Amount"
                    const isItemRemoval = isItemPath and #dataPath == 2 and value == nil
                    if isItemAmount or isItemRemoval then
                        const items = dataReplica.Data.ItemData
                        assert(items == nil or type(items) == "table", "Queued item inventory must be a table.")
                        if isItemAmount then
                            const item = if items ~= nil then items[dataPath[2]] else nil
                            assert(item == nil or type(item) == "table", "Queued item record must be a table.")
                            if value ~= nil then
                                ReplicaUtils:ReconcileSet(dataReplica, dataPath, value)
                            elseif item ~= nil then
                                dataReplica:Set(dataPath, value)
                            end
                        elseif items ~= nil then
                            dataReplica:Set(dataPath, value)
                        end
                    else
                        dataReplica:Set(dataPath, value)
                    end
                end
                processed()
            end

            if message.Type == "StoreProduct" then
                task.defer(function()
                    repeat
                        task.wait()
                    until PlayerClasses[player] or player.Parent == nil
                    while PlayerClasses[player] and player.Parent do
                        local success, delivered = pcall(function()
                            return Nodes.REWARD_STORE_PRODUCT:InvokeSelf(player, message.ProductKey, {
                                WasOfflineGifted = true,
                                Offer = message.Offer
                            })
                        end)
                        if success and delivered then
                            processed()
                            return
                        end
                        task.wait(30)
                    end
                end)
            end

            if message.Type == "GamePayment" then
                task.defer(function()
                    repeat
                        task.wait()
                    until PlayerClasses[player] or player.Parent == nil
                    Nodes.GRANT_PLAYER_GAME_PAYMENT:InvokeSelf(player, message.GamePayment)
                end)
                processed()
            end

            -- // This is not rly working if message.Type == "NewSession" then if
            -- (message.JobId and message.JobId ~= game.JobId) and
            -- player:IsDescendantOf(Players) then player:Kick("Profile loaded in
            -- different server!") end processed() end
        end)

        local _subscribed = Nodes.REPLICA_SUBSCRIBE_PLAYER:InvokeSelf(player, dataReplica)
        Nodes.PLAYER_REPLICA_LOADED:FireSelf(player, dataReplica)
    else
        profile:EndSession()
    end
end

local function viewProfileVersion(userId: number, maxDate: DateTime): (boolean, string)
    local profileKey = tostring(userId)

    local currentProfile = playerProfileStore:GetAsync(profileKey)
    if currentProfile == nil then
        return false, `No profile found for {profileKey}`
    end
    if currentProfile.Session ~= nil then
        currentProfile:EndSession()
        return false, `Profile {profileKey} has an active session. Ending.`
    end

    local query = playerProfileStore:VersionQuery(profileKey, Enum.SortDirection.Descending, nil, maxDate)
    local versionProfile = query:NextAsync()

    if versionProfile == nil then
        return false, `No version found before {maxDate:FormatUniversalTime()}`
    end

    return true, versionProfile.Data
end

local function rollbackProfile(userId: number, maxDate: DateTime, dontSave: boolean): (boolean, string)
    local profileKey = tostring(userId)

    local currentProfile = playerProfileStore:GetAsync(profileKey)
    if currentProfile == nil then
        return false, `No profile found for {profileKey}`
    end
    if currentProfile.Session ~= nil then
        currentProfile:EndSession()
        return false, `Profile {profileKey} has an active session. Ending.`
    end

    local query = playerProfileStore:VersionQuery(profileKey, Enum.SortDirection.Descending, nil, maxDate)
    local versionProfile = query:NextAsync()

    if versionProfile == nil then
        return false, `No version found before {maxDate:FormatUniversalTime()}`
    end

    if dontSave then
        return true, versionProfile
    end

    versionProfile:SetAsync()
    return true, `Rolled back {profileKey} to the latest version before {maxDate:FormatUniversalTime()}`
end

for _, player in Players:GetPlayers() do
    task.defer(loadProfile, player)
end
Players.PlayerAdded:Connect(loadProfile)
Players.PlayerRemoving:Connect(removeProfile)

Nodes.GET_PLAYER_REPLICA:IgnoreClient()
Nodes.GET_PLAYER_REPLICA:Connect(function(player: Player)
    local storage = playerStorage[player]
    if storage then
        return storage.Replica
    else
        local _retries = 0
        for i = 1, 5 do
            if playerStorage[player] then
                return playerStorage[player].Replica
            end
            task.wait(0.1)
        end
    end
end)

Nodes.WIPE_PLAYER:IgnoreClient()
Nodes.WIPE_PLAYER:Connect(function(player: Player)
    local playerStorage = playerStorage[player]
    if playerStorage then
        TournamentClass.WipePlayerDatastoreScores(player)
        playerStorage.Profile.Data = {}
        playerStorage.Profile:EndSession()
    end
end)

Nodes.SEND_DATA_MESSAGE:IgnoreClient()
Nodes.SEND_DATA_MESSAGE:Connect(function(profileKey: string, message: Types.DataMessageParams)
    return playerProfileStore:MessageAsync(profileKey, message)
end)

local function loadViewProfile(userId: number)
    local player = Players:GetPlayerByUserId(userId)
    if player and PlayerClasses[player] then
        return { Data = table.clone(PlayerClasses[player].Replica.Data) }
    end

    local canRequest = Utils:RetryDatastoreRequest(nil, {
        RequestType = Enum.DataStoreRequestType.GetAsync,
        MaxWait = 10
    })
    if not canRequest then
        return nil
    end
    return playerProfileStore:GetAsync(tostring(userId))
end
Nodes.GET_PLAYER_PROFILE:IgnoreClient()
Nodes.GET_PLAYER_PROFILE:Connect(loadViewProfile)

Nodes.ROLLBACK_PROFILE:IgnoreClient()
Nodes.ROLLBACK_PROFILE:Connect(rollbackProfile)

Nodes.VIEW_PROFILE_VERSION:IgnoreClient()
Nodes.VIEW_PROFILE_VERSION:Connect(viewProfileVersion)
