local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DefaultData = require(ServerScriptService.SharedSystems.DataSystem.ServerPlayerDataHandler.DefaultData)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Utils = require(ReplicatedStorage.Shared.Utils)

Nodes.CLIENT_CHANGE_SETTING:Connect(function(player: Player, setting: unknown, value: unknown)
    assert(typeof(setting) == "string", `{player.Name} sent an invalid setting {setting}`)
    assert(typeof(value) ~= "table", `Custom setting handler required!`)

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:SetSettingValue(setting, value)
end)

-- // Presets
Nodes.SAVE_SETTINGS_PRESET:HandleRequest(function(player: Player, presetName: unknown)
    assert(typeof(presetName) == "string", `{player.Name} sent an invalid preset name`)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    return playerClass:SaveSettingsPreset(presetName)
end)

Nodes.LOAD_SETTINGS_PRESET:HandleRequest(function(player: Player, presetIndex: unknown)
    assert(typeof(presetIndex) == "number", `{player.Name} sent an invalid preset index`)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    return playerClass:LoadSettingsPreset(presetIndex)
end)

Nodes.RENAME_SETTINGS_PRESET:HandleRequest(function(player: Player, presetIndex: unknown, newName: unknown)
    assert(typeof(presetIndex) == "number", `{player.Name} sent an invalid preset index`)
    assert(typeof(newName) == "string", `{player.Name} sent an invalid preset name`)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    return playerClass:RenameSettingsPreset(presetIndex, newName)
end)

Nodes.DELETE_SETTINGS_PRESET:HandleRequest(function(player: Player, presetIndex: unknown)
    assert(typeof(presetIndex) == "number", `{player.Name} sent an invalid preset index`)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    return playerClass:DeleteSettingsPreset(presetIndex)
end)

-- // Game
Nodes.CLIENT_TOGGLE_AUTO_SKIP_WAVES:Connect(function(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local newValue = not playerClass:GetSettingValue("AutoSkipWaves")
    local success = playerClass:SetSettingValue("AutoSkipWaves", newValue)
    if success then
        if newValue then
            playerClass:SendSuccess("Enabled Auto Skip Waves!")
        else
            playerClass:SendWarning("Disabled Auto Skip Waves!")
        end
    end
end)
Nodes.CLIENT_TOGGLE_AUTO_UPGRADE_ON_PLACEMENT:Connect(function(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local newValue = not playerClass:GetSettingValue("AutoUpgradeOnPlacement")
    local success = playerClass:SetSettingValue("AutoUpgradeOnPlacement", newValue)
    if success then
        if newValue then
            playerClass:SendSuccess("Enabled Auto-Upgrade Placed Units!")
        else
            playerClass:SendWarning("Disabled Auto-Upgrade Placed Units!")
        end
    end
end)

-- // Traits
Nodes.CLIENT_TOGGLE_TRAIT_FILTER:HandleRequest(function(player: Player, trait: string, newValue: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local traitInfo = Information.Traits:GetTraitInfo(trait)
    assert(traitInfo, `Player {player.Name} tried filtering an invalid trait {trait}`)
    assert(typeof(newValue) == "boolean", `Player {player.Name} sent an invalid value {newValue}`)

    playerClass:Set({ "Settings", "TraitFiltering", trait }, newValue)
    return true
end)

Nodes.CLIENT_CLEAR_TRAIT_FILTERS:HandleRequest(function(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:Set({ "Settings", "TraitFiltering" }, {})
    return true
end)

-- // Stat Potential
Nodes.CLIENT_TOGGLE_STAT_FILTER:HandleRequest(function(
    player: Player,
    statName: string,
    statGrade: string,
    newValue: boolean
)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local gradeInfo = Information.StatPotential.Stats.Damage[statGrade]
    assert(gradeInfo, `Player {player.Name} tried filtering an invalid statGrade {statGrade}`)
    assert(typeof(newValue) == "boolean", `Player {player.Name} sent an invalid value {newValue}`)
    assert(Information.StatPotential.Stats[statName], `Player {player.Name} sent an invalid statName {statName}`)

    playerClass:ReconcileSet({ "Settings", "StatFiltering", statName, statGrade }, newValue)
    return true
end)

Nodes.CLIENT_CLEAR_STAT_FILTERS:HandleRequest(function(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:Set({ "Settings", "StatFiltering" }, {})
    return true
end)

-- // Equipment
Nodes.CLIENT_TOGGLE_EQUIPMENT_STAT_FILTER:Connect(function(player: Player, rarity: string, newValue: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local rarityRanges = Information.Equipment.StatRange[rarity]
    assert(rarityRanges, `Player {player.Name} tried filtering an invalid rarity {rarity}`)
    assert(typeof(newValue) == "boolean", `Player {player.Name} sent an invalid value {newValue}`)

    playerClass:Set({ "Settings", "EquipmentStatFiltering", rarity }, newValue)
    return true
end)

Nodes.CLIENT_CLEAR_EQUIPMENT_STAT_FILTERS:Connect(function(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:Set({ "Settings", "EquipmentStatFiltering" }, {})
    return true
end)

-- // Lobby
Nodes.CLIENT_TOGGLE_HOTBAR_CURRENCY:Connect(function(player: Player, itemName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local itemInfo = Information:GetAsset(itemName) or {}
    local isHotbarDisplayable = itemInfo.HotbarDisplayable
    assert(
        isHotbarDisplayable,
        `Player {player.Name} attempted to display a non displayable hotbar currency {itemName}`
    )

    local currencies = playerClass:Get({ "Settings", "HotbarCurrencies" })
    local index = table.find(currencies, itemName)
    if index then
        playerClass.Replica:TableRemove({ "Settings", "HotbarCurrencies" }, index)
        playerClass:SendDefault(`No longer displaying {itemInfo.DisplayName}!`)
    elseif #currencies >= Information.MaxHotbarCurrencies then
        playerClass:SendWarning(`You can only display up to {Information.MaxHotbarCurrencies} items at once!`)
    else
        playerClass.Replica:TableInsert({ "Settings", "HotbarCurrencies" }, itemName)
        playerClass:SendSuccess(`Now displaying {itemInfo.DisplayName}!`)
    end
end)

Nodes.CLIENT_EQUIP_LOBBY_MUSIC:Connect(function(player: Player, musicName: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    assert(playerClass:HasAsset(musicName), `Player {player.Name} tried equipping a lobby music they don't own`)

    local equippedMusic = playerClass:Get({ "Settings", "LobbyMusic" })
    local index = table.find(equippedMusic, musicName)
    if index then
        playerClass:TableRemove({ "Settings", "LobbyMusic" }, index)
    else
        playerClass:TableInsert({ "Settings", "LobbyMusic" }, musicName)
    end
end)

-- // Summon
Nodes.CHANGE_AUTOSELL_SETTING:Connect(function(
    player: Player,
    bannerId: number,
    rarity: string,
    isShiny: boolean,
    value: boolean
)
    local activeBanner = Nodes.GET_ACTIVE_BANNER:InvokeSelf(bannerId)
    assert(activeBanner, `Banner with key {bannerId} doesn't exist or not initialized!`)

    local bannerInfo = activeBanner:GetBannerInfo()
    assert(bannerInfo, `Banner info not found for banner:{bannerId}!`)
    assert(bannerInfo.Rates[rarity], `Rarity:{rarity} not found in rates for banner with key:{bannerId}!`)
    assert(typeof(value) == "boolean", `Value arg is not valid!`)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)

    local settingKey = if isShiny then `{rarity}Shiny` else rarity
    playerClass:ReconcileSet({ "Settings", "AutoSell", bannerId, settingKey }, value)
end)

-- // Lootbox
Nodes.CHANGE_LOOTBOX_AUTOSELL_SETTING:Connect(function(
    player: Player,
    lootboxType: string,
    assetName: string,
    isShiny: boolean,
    value: boolean
)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    if not playerClass:Debounce("ChangeLootboxAutoSell", 0.25) then
        return
    end

    assert(Utils:VerifyString(assetName), `Player {player.Name} sent an invalid assetName {assetName}`)
    assert(typeof(value) == "boolean", `Player {player.Name} sent an invalid value {value}`)

    local lootboxInfo = Information:GetAsset(lootboxType)
    assert(lootboxInfo, `Lootbox info not found for {lootboxType}!`)
    assert(
        lootboxInfo.SubType == "Lootbox" or string.find(lootboxType, "ExpeditionGeode"),
        `Lootbox type {lootboxType} is not a lootbox!`
    )

    local rewards = lootboxInfo.Rewards or {}
    local hasReward = false

    for _, rewardEntry in rewards do
        if rewardEntry.Asset == assetName then
            hasReward = true
            break
        end
    end
    assert(hasReward, `Player {player.Name} sent an invalid assetName {assetName}`)

    local settingKey = if isShiny then `{assetName}_Shiny` else assetName
    playerClass:ReconcileSet({ "Settings", "LootboxAutoSell", lootboxType, settingKey }, value)
end)

-- // Summon
Nodes.FAVORITE_AREA:Connect(function(player: Player, areaName: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    if not playerClass:Debounce("ChangeSetting", 0.2) then
        return
    end

    local areaInfo = Information.Areas.List[areaName]
    assert(areaInfo, `Player {player.Name} sent an invalid areaName {areaName}`)

    local settingPath = { "Settings", "FavoriteAreas", areaName }
    local currentValue = playerClass:Get(settingPath)
    if currentValue then
        playerClass:ReconcileSet(settingPath, nil)
    else
        playerClass:ReconcileSet(settingPath, os.time())
    end
end)

-- // Shops
Nodes.FAVORITE_SHOP:HandleRequest(function(player: Player, dataKey: unknown, shopKey: unknown, favorite: unknown)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    if typeof(dataKey) ~= "string" or typeof(shopKey) ~= "string" or typeof(favorite) ~= "boolean" then
        return false
    end
    if #dataKey > 128 or #shopKey > 128 then
        return false
    end

    -- Validate against the registered shop, including temporary event shops.
    local shop = Nodes.SHOP_GET:InvokeSelf(dataKey)
    local definition = shop and shop:GetShopInfo(shopKey)
    if not definition then
        return false
    end
    if not playerClass:Debounce(`FavoriteShop/{dataKey}/{shopKey}`, 0.2) then
        return false
    end

    local settingPath = { "Settings", "FavoriteShops", dataKey, shopKey }
    playerClass:ReconcileSet(settingPath, if favorite then os.time() else nil)
    return true
end)

-- // Testing
Nodes.TESTING_RESET_DATA:Connect(function(player: Player)
    assert(Information:HasGroupRank(player, Information.RoleRanks.Tester), `No permission {player.Name}`)
    assert(Information:IsTestPlace(), `Unable to reset data outside of test place!`)

    Nodes.WIPE_PLAYER:FireSelf(player)
end)

Nodes.TESTING_RESET_SETTINGS:Connect(function(player: Player)
    assert(Information:HasGroupRank(player, Information.RoleRanks.Tester), `No permission {player.Name}`)
    assert(Information:IsTestPlace(), `Unable to reset data outside of test place!`)

    local playerClass = PlayerClasses[player]
    playerClass:SetValues({}, {
        Settings = TableUtils.Copy(DefaultData.Settings, true),
        Keybinds = TableUtils.Copy(DefaultData.Keybinds, true)
    })
end)
