local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CosmeticMountBridge =
    require(game:GetService("ServerScriptService").SharedSystems.MountSystem.CosmeticMountBridge)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitCosmeticMounts = require(ReplicatedStorage.Shared.UnitCosmeticMounts)

local CosmeticKeys = {
    ALL = { "Animation", "VFX", "Model" },
    ANIMATION = { "Animation" },
    VFX = { "VFX" },
    MODEL = { "Model" }
}

local Cosmetic = {}

local cosmeticReplica = ReplicaServer.New({
    Token = ReplicaServer.Token("CosmeticData"),
    Data = {}
})

function Cosmetic.GetReplicatedUnitData(player: Player, unitId: Types.UnitID)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local unitData = playerClass:GetUnitData(unitId)
    if unitData then
        local skinData = playerClass:GetUnitEquippedSkinData(unitId) or {}
        local skinName = skinData.Asset

        if skinName == "PlayerSkin" then
            skinName = nil
        end

        return {
            Unit = unitData.Asset,
            Skin = skinName,
            Shiny = unitData.Shiny
        }
    end
end

function Cosmetic.UpdateReplicatedCosmeticData(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local cosmeticData = playerClass:Get({ "CosmeticData" })
    if not cosmeticData then
        return
    end

    cosmeticReplica:Set({ player.Name }, {
        Animation = Cosmetic.GetReplicatedUnitData(player, cosmeticData.Animation),
        VFX = Cosmetic.GetReplicatedUnitData(player, cosmeticData.VFX),
        Model = Cosmetic.GetReplicatedUnitData(player, cosmeticData.Model)
    })
end

function Cosmetic.Equip(player: Player, unitId: string, cosmeticType: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local cosmeticData = playerClass:Get({ "CosmeticData" })
    assert(cosmeticData, `Cosmetic data not found for {player.Name}`)
    assert(Information:IsCosmeticAvaliable(unitData.Asset), "Cosmetic not avaliable for this unit!")

    local keysToEquip = CosmeticKeys[cosmeticType]
    assert(keysToEquip, `Invalid cosmeticType {cosmeticType}`)

    if table.find(keysToEquip, "Model") and UnitCosmeticMounts.Get(unitData.Asset) then
        CosmeticMountBridge.Validate(player, unitData.Asset, unitData)
    end

    local newCosmeticData = table.clone(cosmeticData)
    for _, key in keysToEquip do
        newCosmeticData[key] = unitId
    end

    playerClass:Set({ "CosmeticData" }, newCosmeticData)
    Cosmetic.UpdateReplicatedCosmeticData(player)
    Nodes.EMOTE_FORCE_STOP:FireAllClients(player.UserId)
    CosmeticMountBridge.Refresh(player)
    Nodes.MOUNT_REQUEST_DISMOUNT:FireSelf(player, true)
end

function Cosmetic.Unequip(player: Player, unitId: string, cosmeticType: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local cosmeticData = playerClass:Get({ "CosmeticData" })
    assert(cosmeticData, `Cosmetic data not found for {player.Name}`)

    local keysToRemove = CosmeticKeys[cosmeticType]
    assert(keysToRemove, `Invalid cosmeticType {cosmeticType}`)

    local newCosmeticData = table.clone(cosmeticData)
    for _, key in keysToRemove do
        if newCosmeticData[key] == unitId then
            newCosmeticData[key] = nil
        end
    end

    playerClass:Set({ "CosmeticData" }, newCosmeticData)
    Cosmetic.UpdateReplicatedCosmeticData(player)
    CosmeticMountBridge.Refresh(player)
end

function Cosmetic.UnequipUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local cosmeticData = playerClass:Get({ "CosmeticData" })
    assert(cosmeticData, `Cosmetic data not found for {player.Name}`)

    local newCosmeticData = table.clone(cosmeticData)
    local hasChanged = false

    for _, key in CosmeticKeys.ALL do
        if newCosmeticData[key] == unitId then
            newCosmeticData[key] = nil
            hasChanged = true
        end
    end

    if hasChanged then
        playerClass:Set({ "CosmeticData" }, newCosmeticData)
        Cosmetic.UpdateReplicatedCosmeticData(player)
        CosmeticMountBridge.Refresh(player)
    end
end

function Cosmetic.UpdateReplication(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    cosmeticReplica:Subscribe(player)
end

function Cosmetic.OnPlayerClassAdded(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    Cosmetic.UpdateReplicatedCosmeticData(player)
    Cosmetic.UpdateReplication(player)
    CosmeticMountBridge.Refresh(player)

    playerClass.Maid:GiveTask(player.CharacterAppearanceLoaded:Connect(function()
        cosmeticReplica:FireAllClients(player)
    end))
end

function Cosmetic.OnPlayerRemoving(player: Player)
    cosmeticReplica:Set({ player.Name }, nil)
    cosmeticReplica:Unsubscribe(player)
end

Players.PlayerRemoving:Connect(Cosmetic.OnPlayerRemoving)

-- NODE Connections
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(Cosmetic.OnPlayerClassAdded)

Nodes.COSMETIC_EQUIP:Connect(Cosmetic.Equip)
Nodes.COSMETIC_UNEQUIP:Connect(Cosmetic.Unequip)

Nodes.COSMETIC_UNEQUIP_UNIT:IgnoreClient()
Nodes.COSMETIC_UNEQUIP_UNIT:Connect(Cosmetic.UnequipUnit)
