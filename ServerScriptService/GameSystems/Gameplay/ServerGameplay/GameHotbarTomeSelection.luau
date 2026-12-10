--[[

GameHotbarTomeSelection

Builds tome-selection operations supplied by the gameplay composition root. Selection
classes stay branch-local without making GameHotbarClass depend on AbilityInputClass.

--]]

const GameHotbarClass =
    require("@game/ServerScriptService/GameSystems/Gameplay/ServerGameplay/GameClass/GameHotbarClass")
const Information = require("@game/ReplicatedStorage/Shared/Information")
const Maid = require("@packages/Maid")
const Nodes = require("@game/ReplicatedStorage/Nodes")

const GameHotbarTomeSelection = {}

function GameHotbarTomeSelection.onExpeditionTomeSelected(self: GameHotbarClass.Class, itemId: string)
    if not itemId or not self:HasItem(itemId) then
        self.PlayerClass:SendWarning("You don't have that item anymore!")
        return
    end
    const gameClass = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(self.Player)
    const itemData = self:GetItem(itemId)
    const traitName = itemData.Trait

    const cancelMaid = Maid.new()
    cancelMaid:GiveTask(self.ItemRemoved:Connect(function(removedId)
        if removedId == itemId then
            self.Maid.SelectionCancel = nil
            self.Maid.Selection = nil
        end
    end))

    const UnitSelectionClass =
        require("@game/ServerScriptService/GameSystems/UnitSystem/AbilityInputClass/UnitSelection")
    local invalidMessage: string?
    const selection = UnitSelectionClass.new({
        Title = `Apply {traitName} Tome`,
        Description = `Select a unit to apply {traitName} to!`,
        Player = self.Player,
        GameClass = gameClass,

        OnVerifyResponse = function(unit)
            invalidMessage = nil
            -- local owner = unit:GetOwner() if owner ~= self.Player then
            -- self.PlayerClass:SendWarning("You can only apply a trait to your own
            -- units!") return false end
            if not self:HasItem(itemId) then
                invalidMessage = "You don't have that item anymore!"
                return false
            end
            if unit:IsClone() then
                invalidMessage = "You can't apply a trait to a summoned unit!"
                return false
            end
            return
        end,
        OnResponse = function(unit)
            cancelMaid:Destroy()
            if not unit then
                return
            end

            self:ApplyExpeditionTome(unit, itemId, traitName)
        end
    } :: UnitSelectionClass.Parameters)
    selection.HandleInvalidResponse = function(input, ...)
        const message = invalidMessage
        invalidMessage = nil
        if message then
            input.PlayerClass:SendWarning(message)
        else
            UnitSelectionClass.HandleInvalidResponse(input, ...)
        end
    end
    self.Maid.SelectionCancel = cancelMaid
    self.Maid.Selection = selection :: {}
end

function GameHotbarTomeSelection.onEquipmentTomeSelected(self: GameHotbarClass.Class, itemId: string)
    if not itemId or not self:HasItem(itemId) then
        self.PlayerClass:SendWarning("You don't have that item anymore!")
        return
    end
    const gameClass = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(self.Player)
    const itemData = self:GetItem(itemId)

    const equipmentData = itemData.Equipment
    const equipment = equipmentData.Asset
    const equipmentType = Information.Equipment:GetEquipmentType(equipment)
    const equipmentDisplayName = Information:GetAssetDisplayName(equipment)

    const cancelMaid = Maid.new()
    cancelMaid:GiveTask(self.ItemRemoved:Connect(function(removedId)
        if removedId == itemId then
            self.Maid.SelectionCancel = nil
            self.Maid.Selection = nil
        end
    end))

    const UnitSelectionClass =
        require("@game/ServerScriptService/GameSystems/UnitSystem/AbilityInputClass/UnitSelection")
    const selection = UnitSelectionClass.new({
        Title = `Apply {equipmentDisplayName} Equipment Tome`,
        Description = `Select a unit to apply {equipmentDisplayName} Equipment to!`,
        Player = self.Player,
        GameClass = gameClass,

        OnVerifyResponse = function(unit)
            if not self:HasItem(itemId) then
                self.PlayerClass:SendWarning("You don't have that item anymore!")
                return false
            end
            if unit:IsClone() then
                self.PlayerClass:SendWarning("You can't apply an equipment to a summoned unit!")
                return false
            end

            const currentEquipment = unit:GetEquipmentData() or {}
            for _, equippedData in currentEquipment do
                if equippedData.Asset == equipment then
                    self.PlayerClass:SendWarning("This unit already has that equipment!")
                    return false
                end
            end

            if not unit:GetFreeEquipmentSlotIndex(equipmentType) then
                self.PlayerClass:SendWarning("This unit doesn't have an empty equipment slot!")
                return false
            end
            return
        end,
        OnResponse = function(unit)
            cancelMaid:Destroy()

            if not unit then
                return
            end

            const currentEquipment = unit:GetEquipmentData() or {}
            for _, equippedData in currentEquipment do
                if equippedData.Asset == equipment then
                    self.PlayerClass:SendWarning("This unit already has that equipment!")
                    return
                end
            end

            const freeIndex = unit:GetFreeEquipmentSlotIndex(equipmentType)
            warn(freeIndex)
            if not freeIndex then
                self.PlayerClass:SendWarning("This unit doesn't have an empty equipment slot!")
                return
            end

            self:ApplyEquipmentTome(unit, itemId, equipmentData, freeIndex)
        end
    } :: UnitSelectionClass.Parameters)
    self.Maid.SelectionCancel = cancelMaid
    self.Maid.Selection = selection :: {}
end

return GameHotbarTomeSelection
