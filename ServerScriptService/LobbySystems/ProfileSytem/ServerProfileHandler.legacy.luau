local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local Types = require(Shared:WaitForChild("Types"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local GuildService = require(ServerScriptService.SharedSystems.GuildSystem.GuildService)

const CLEANUP_DURATION = 60 * 5

local Profiles = {}

local function decayProfile(userId: number)
    if not Profiles[userId] then
        return
    end

    local d = Profiles[userId].Updated
    task.delay(CLEANUP_DURATION, function()
        if not Profiles[userId] or Profiles[userId].Updated ~= d then
            return
        end
        Profiles[userId] = nil
    end)
end

local function getEquippedPlayerAccessories(playerData: {}): { Types.AssetID }
    local accessoryInventory = playerData.AccessoryData or {}
    local output = {}

    for assetId, assetData in accessoryInventory do
        if not assetData.PlayerEquipped then
            continue
        end

        table.insert(output, {
            Id = assetId,
            Name = assetData.Name
        })
    end
    return output
end

local function stripPlayerData(playerData: {})
    local profileData = playerData.ProfileData or {}

    -- Profile Units
    local unitData = playerData.UnitData or {}
    local showcasedUnits = {}

    for _, unitId in profileData.UnitShowcase or {} do
        if not unitData[unitId] then
            continue
        end
        showcasedUnits[unitId] = unitData[unitId]
    end

    -- Profile Units' Skins
    local skinData = playerData.SkinData or {}
    local showcasedSkins = {}

    for _, unitData in showcasedUnits do
        local skinId = unitData.Skin
        if skinId then
            showcasedSkins[skinId] = skinData[skinId]
        end
    end

    -- Profile Units' Accessories
    local accessoryData = playerData.AccessoryData or {}
    local showcasedAccessories = {}

    for _, unitData in showcasedUnits do
        local accessoryId = unitData.Accessory
        if accessoryId then
            showcasedAccessories[accessoryId] = accessoryData[accessoryId]
        end
    end

    -- Profile Units' Equipment
    local equipmentData = playerData.EquipmentData or {}
    local showcasedEquipment = {}

    for _, unitData in showcasedUnits do
        local unitEquipment = unitData.Equipment or {}
        for _, equipmentId in unitEquipment do
            if equipmentId then
                showcasedEquipment[equipmentId] = equipmentData[equipmentId]
            end
        end
    end

    -- Player Accessories
    local playerAccessoryIds = getEquippedPlayerAccessories(playerData)
    for _, accessoryInfo in playerAccessoryIds do
        local accessoryId = accessoryInfo.Id
        showcasedAccessories[accessoryId] = accessoryData[accessoryId]
    end

    -- Title
    local equippedTitle = profileData.EquippedTitle
    local titleData = playerData.TitleData or {}
    local replicatedTitleData = {}

    if equippedTitle then
        replicatedTitleData[equippedTitle] = titleData[equippedTitle]
    end
    for _, titleId in profileData.TitleBadges or {} do
        replicatedTitleData[titleId] = titleData[titleId]
    end

    -- Public Stats
    local playerStats = playerData.Stats or {}
    local publicStats = {}

    for stat in Information.PublicPlayerStats do
        publicStats[stat] = playerStats[stat]
    end

    return {
        Level = playerData.Level,
        Exp = playerData.Exp,
        HotbarData = playerData.HotbarData,
        UnitData = showcasedUnits,
        EquipmentData = showcasedEquipment,
        SkinData = showcasedSkins,
        AccessoryData = showcasedAccessories,
        PlayerAccessories = playerAccessoryIds,
        Stats = publicStats,
        CosmeticData = playerData.CosmeticData,
        TitleData = replicatedTitleData,
        Settings = playerData.Settings,
        ProfileData = profileData
    }
end

local function getProfile(userId: number)
    if not Utils:VerifyNumber(userId) then
        return
    end

    local now = os.time()
    if Profiles[userId] then
        Profiles[userId].Updated = now
        decayProfile(userId)
        return Profiles[userId]
    end

    local profile = Nodes.GET_PLAYER_PROFILE:InvokeSelf(userId)
    if not profile or not profile.Data then
        return
    end

    -- Store needed data to return
    Profiles[userId] = {
        Updated = now,
        PlayerData = stripPlayerData(profile.Data),
        GuildData = GuildService.GetPublicGuildDataFromUserId(userId)
    }
    decayProfile(userId)

    return Profiles[userId]
end

local function fetchPlayerProfile(player: Player, userName: string)
    local playerClass = PlayerClasses[player]
    local userId = Nodes.GET_USERID_FROM_NAME:InvokeSelf(userName)
    if not userId then
        playerClass:SendWarning(`Could not find player to look up..`)
        return
    end

    local profileData = getProfile(userId)
    if not profileData then
        playerClass:SendWarning(`Could not load players profile..`)
        return
    end
    return profileData
end

-- Titles
local function addTitle(player: Player, titleName: string, extraData: {}?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddTitle(titleName, extraData)
end

local function removeTitle(player: Player, titleId: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveTitle(titleId, amount)
end

local function equipTitle(player: Player, titleName: string)
    local playerClass = PlayerClasses[player]
    return playerClass:EquipTitle(titleName)
end

local function unequipTitle(player: Player)
    local playerClass = PlayerClasses[player]
    return playerClass:UnequipTitle()
end

-- Banners
local function addProfileBanner(player: Player, bannerName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddProfileBanner(bannerName, amount)
end

local function removeProfileBanner(player: Player, bannerName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveProfileBanner(bannerName, amount)
end

local function equipProfileBanner(player: Player, bannerName: string)
    local playerClass = PlayerClasses[player]
    return playerClass:EquipProfileBanner(bannerName)
end

-- Unit showcase
local function addUnitToShowcase(player: Player, slotIndex: number, unitId: Types.UnitID)
    local playerClass = PlayerClasses[player]
    return playerClass:AddUnitToShowcase(unitId, slotIndex)
end

local function removeUnitShowcase(player: Player, slotIndex: number)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveShowcaseIndex(slotIndex)
end

-- Profile Title Badges
local function addProfileBadge(player: Player, titleId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:AddProfileTitleBadge(titleId)
end
local function removeProfileBadge(player: Player, titleId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveProfileTitleBadge(titleId)
end

-- Profile Emotes
local function equipProfileEmote(player: Player, emoteName: string | nil)
    local playerClass = PlayerClasses[player]
    return playerClass:EquipProfileEmote(emoteName)
end

-- Server
Nodes.ADD_TITLE:IgnoreClient()
Nodes.ADD_TITLE:Connect(addTitle)

Nodes.REMOVE_TITLE:IgnoreClient()
Nodes.REMOVE_TITLE:Connect(removeTitle)

Nodes.ADD_PROFILE_BANNER:IgnoreClient()
Nodes.ADD_PROFILE_BANNER:Connect(addProfileBanner)

Nodes.REMOVE_PROFILE_BANNER:IgnoreClient()
Nodes.REMOVE_PROFILE_BANNER:Connect(removeProfileBanner)

Nodes.GET_PROFILE:IgnoreClient()
Nodes.GET_PROFILE:Connect(fetchPlayerProfile)

-- Server & Client
Nodes.FETCH_PROFILE:HandleRequest(fetchPlayerProfile)

Nodes.EQUIP_TITLE:Connect(equipTitle)
Nodes.UNEQUIP_TITLE:Connect(unequipTitle)

Nodes.EQUIP_PROFILE_BANNER:Connect(equipProfileBanner)

Nodes.ADD_UNIT_SHOWCASE:Connect(addUnitToShowcase)
Nodes.REMOVE_UNIT_SHOWCASE:Connect(removeUnitShowcase)

Nodes.ADD_PROFILE_BADGE:Connect(addProfileBadge)
Nodes.REMOVE_PROFILE_BADGE:Connect(removeProfileBadge)

Nodes.SET_PROFILE_EMOTE:Connect(equipProfileEmote)
