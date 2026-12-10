local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(ReplicatedStorage.Shared.Types)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local Unit = {}

-- // Utils
function Unit.VerifyFoodItem(itemName: string, amount: number)
    assert(Information.Items[itemName] and Information.Items[itemName].EXP)
end

function Unit.FindHotbarIndex(player: Player, unitId: string): string?
    local playerClass = PlayerClasses[player]
    return playerClass:FindHotbarIndex(unitId)
end

-- // Add/Remove units
function Unit.AddUnit(player: Player, unitName: string, extraData: {}?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddUnit(unitName, extraData)
end

function Unit.RemoveUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveUnit(unitId)
end

-- // Equip/Unequip units
function Unit.FavoriteUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    if unitData.Favorited then
        playerClass:Set({ "UnitData", unitId, "Favorited" }, nil)
    else
        playerClass:Set({ "UnitData", unitId, "Favorited" }, os.time())
    end
    return true
end

function Unit.LockUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    if unitData.Locked then
        playerClass:Set({ "UnitData", unitId, "Locked" }, nil)
    else
        playerClass:Set({ "UnitData", unitId, "Locked" }, true)
    end
    return true
end

function Unit.NormalizeShinyUnits(player: Player, unitIds: { string })
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:NormalizeShinyUnits(unitIds)
end

function Unit.AscendUnit(player: Player, unitId: string, dupeUnitIds: { [string]: true })
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:AscendUnit(unitId, dupeUnitIds)
end

function Unit.SwapTrait(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:SwapUnitTrait(unitId)
end

function Unit.SellUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:SellAsset("Unit", unitId)
end

function Unit.SellUnits(player: Player, toSell: { [Types.UnitID]: true })
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:SellAssets("Unit", toSell)
end

-- // Equip/Unequip units by hotbar slot
function Unit.UnequipHotbarSlot(player: Player, slotIndex: string)
    local playerClass = PlayerClasses[player]
    return playerClass:UnequipHotbarSlot(slotIndex)
end

-- Add/Set exp
function Unit.AddExp(player: Player, unitId: string, amount: number)
    local playerClass = PlayerClasses[player]
    return playerClass:AddUnitExp(unitId, amount)
end

function Unit.SetExp(player: Player, unitId: string, amount: number)
    local playerClass = PlayerClasses[player]
    return playerClass:SetUnitExp(unitId, amount)
end

--  Feed unit
function Unit.FeedUnit(player: Player, unitId: string, items: { [Types.ItemName]: number })
    local playerClass = PlayerClasses[player]
    return playerClass:FeedUnit(unitId, items)
end

function Unit.UnequipAllEquipment(player: Player, unitId: Types.UnitID)
    local playerClass = PlayerClasses[player]
    return playerClass:UnequipAllEquipment(unitId)
end

--  Stat Reroll & Transfers & Misc
function Unit.TryRerollPotentials(player: Player, unitId: Types.UnitID, locked: { string }, isSkipping: boolean)
    local playerClass = PlayerClasses[player]
    return playerClass:RollPotentials(unitId, locked, isSkipping)
end

function Unit.StatTransfer(player: Player, unitId: Types.UnitID, unitId2: Types.UnitID, selectedStats: { string })
    local playerClass = PlayerClasses[player]
    return playerClass:TransferStats(unitId, unitId2, selectedStats)
end

function Unit.ShinyTransfer(player: Player, unitId: Types.UnitID, unitId2: Types.UnitID)
    local playerClass = PlayerClasses[player]
    return playerClass:TransferShiny(unitId, unitId2)
end

-- function Unit.FuseUnits(player: Player, unitId: Types.UnitID, units: { Types.UnitID })
-- local playerClass = PlayerClasses[player] return playerClass:FuseUnits(unitId, units)
-- end

--  Skins
function Unit.AddSkin(player: Player, skinName: string, extraData: {}?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddSkin(skinName, extraData)
end

function Unit.SellSkin(player: Player, skinId: Types.SkinID)
    local playerClass = PlayerClasses[player]
    return playerClass:SellSkin(skinId)
end

function Unit.SellSkins(player: Player, skins: { [Types.SkinID]: true })
    local playerClass = PlayerClasses[player]
    return playerClass:SellSkins(skins)
end

function Unit.RemoveSkin(player: Player, skinId: Types.SkinID)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveSkin(skinId)
end

function Unit.EquipSkinToUnit(player: Player, skinId: Types.SkinID, unitId: Types.UnitID)
    local playerClass = PlayerClasses[player]

    if not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You can't manage units while in a match!")
        return
    end

    return playerClass:EquipUnitSkin(skinId, unitId)
end

function Unit.UnequipSkinFromUnitId(player: Player, unitId: Types.UnitID)
    local playerClass = PlayerClasses[player]
    if not playerClass:IsUnitManagementAllowed() then
        return
    end
    return playerClass:UnequipUnitSkinFromUnitID(unitId)
end

function Unit.UnequipSkinFromSkinId(player: Player, skinId: Types.SkinID)
    local playerClass = PlayerClasses[player]
    if not playerClass:IsUnitManagementAllowed() then
        return
    end
    return playerClass:UnequipUnitSkinFromSkinID(skinId)
end

-- Accessories
function Unit.EquipAccessoryToUnit(player: Player, accessoryId: Types.UUID, unitId: Types.UUID)
    local playerClass = PlayerClasses[player]
    if not playerClass:IsUnitManagementAllowed() then
        return
    end
    return playerClass:EquipUnitAccessory(accessoryId, unitId)
end

function Unit.UnequipAccessoryFromUnitId(player: Player, unitId: Types.UUID)
    local playerClass = PlayerClasses[player]
    if not playerClass:IsUnitManagementAllowed() then
        return
    end
    return playerClass:UnequipUnitAccessoryFromUnitID(unitId)
end

function Unit.UnequipAccessoryFromAccessoryId(player: Player, accessoryId: Types.UUID)
    local playerClass = PlayerClasses[player]
    if not playerClass:IsUnitManagementAllowed() then
        return
    end
    return playerClass:UnequipUnitAccessoryFromAccessoryID(accessoryId)
end

-- // NODE Connections

-- SERVER ONLY
Nodes.FIND_HOTBAR_INDEX:IgnoreClient()
Nodes.FIND_HOTBAR_INDEX:Connect(Unit.FindHotbarIndex)

Nodes.UNIT_ADD:IgnoreClient()
Nodes.UNIT_ADD:Connect(Unit.AddUnit)

Nodes.UNIT_REMOVE:IgnoreClient()
Nodes.UNIT_REMOVE:Connect(Unit.RemoveUnit)

Nodes.UNIT_ADD_EXP:IgnoreClient()
Nodes.UNIT_ADD_EXP:Connect(Unit.AddExp)

Nodes.UNIT_SET_EXP:IgnoreClient()
Nodes.UNIT_SET_EXP:Connect(Unit.SetExp)

Nodes.SKIN_ADD:IgnoreClient()
Nodes.SKIN_ADD:Connect(Unit.AddSkin)

Nodes.SKIN_REMOVE:IgnoreClient()
Nodes.SKIN_REMOVE:Connect(Unit.RemoveSkin)

-- SERVER / CLIENT
Nodes.UNIT_UNEQUIP_EQUIPMENT_ALL:Connect(Unit.UnequipAllEquipment)

Nodes.UNIT_FAVORITE:Connect(Unit.FavoriteUnit)
Nodes.UNIT_LOCK:Connect(Unit.LockUnit)
Nodes.UNIT_SELL:Connect(Unit.SellUnit)
Nodes.UNIT_FEED:Connect(Unit.FeedUnit)
Nodes.UNIT_SELL_TABLE:Connect(Unit.SellUnits)

Nodes.TRY_UNIT_REROLL_POTENTIAL:Connect(Unit.TryRerollPotentials)
Nodes.UNIT_STAT_TRANSFER:HandleRequest(Unit.StatTransfer)
Nodes.UNIT_SHINY_TRANSFER:HandleRequest(Unit.ShinyTransfer)
Nodes.UNIT_NORMALIZE_TABLE:HandleRequest(Unit.NormalizeShinyUnits)
Nodes.UNIT_ASCENSION:HandleRequest(Unit.AscendUnit)
Nodes.UNIT_SWAP_TRAIT:HandleRequest(Unit.SwapTrait)
-- Nodes.UNIT_FUSE_UNITS:Connect(Unit.FuseUnits)

-- Skins
Nodes.SKIN_SELL:Connect(Unit.SellSkin)
Nodes.SKIN_SELL_TABLE:Connect(Unit.SellSkins)

Nodes.SKIN_EQUIP:Connect(Unit.EquipSkinToUnit)
Nodes.SKIN_UNEQUIP_FROM_UNIT_ID:Connect(Unit.UnequipSkinFromUnitId)
Nodes.SKIN_UNEQUIP_FROM_SKIN_ID:Connect(Unit.UnequipSkinFromSkinId)

-- Accessories
Nodes.ACCESSORY_EQUIP:Connect(Unit.EquipAccessoryToUnit)
Nodes.ACCESSORY_UNEQUIP_FROM_UNIT_ID:Connect(Unit.UnequipAccessoryFromUnitId)
Nodes.ACCESSORY_UNEQUIP_FROM_ACCESSORY_ID:Connect(Unit.UnequipAccessoryFromAccessoryId)
