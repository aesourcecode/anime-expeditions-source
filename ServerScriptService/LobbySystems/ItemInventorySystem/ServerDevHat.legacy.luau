local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

const GIFTER_ITEM = "DevHatGifter"

local function onGiftDevHatRequest(player: Player, targetUserId: number)
    assert(Information.DevHats:HasHat(player), `Player {player.Name} attempted to gift a dev hat!`)

    local target = Players:GetPlayerByUserId(targetUserId)
    local playerClass = PlayerClasses[player]
    local targetClass = PlayerClasses[target]
    if not playerClass or not targetClass then
        return
    end

    local assetName = Information.DevHats:GetHatAssetName(player)
    if targetClass:HasAsset(assetName) then
        playerClass:SendWarning(`{target.DisplayName} already has your hat!`)
    else
        local _, assetData = targetClass:AddAccessory(assetName, nil, true)
        targetClass:PromptObtainedRewards({ { Asset = assetName, Data = assetData } })
        targetClass:SendSuccess(`{player.DisplayName} gifted you their hat!`, 10)
        playerClass:SendSuccess(`{target.DisplayName} received your hat!`)
    end
end

local function giveDevHatGifter(player: Player, playerClass: PlayerClasses.Class)
    if not Information.DevHats:HasHat(player) then
        return
    end

    if not playerClass:HasAsset(GIFTER_ITEM) then
        playerClass:AddItem(GIFTER_ITEM)
    end
end

Nodes.GIFT_DEV_HAT:Connect(onGiftDevHatRequest)
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(giveDevHatGifter)
