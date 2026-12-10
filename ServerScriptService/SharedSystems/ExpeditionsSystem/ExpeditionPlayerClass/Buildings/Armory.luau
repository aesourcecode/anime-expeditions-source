local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local BaseBuilding = require(script.Parent.BaseBuilding)

local Armory = {}
Armory.__index = Armory

export type Class = BaseBuilding.Class & {}

function Armory.new(player: Player)
    local self = setmetatable(BaseBuilding.new(player, script.Name) :: any, Armory) :: Class
    setmetatable(Armory, BaseBuilding)

    self:Initialize()
    return self
end

function Armory.Initialize(self: Class) end

function Armory.OnUpgraded(self: Class, newUpgrade: number) end

function Armory.RerollEquipment(self: Class, equipmentId: string, lockedStats: {}?, isSkipping: boolean?)
    self.PlayerClass:RerollEquipmentStats(equipmentId, lockedStats, isSkipping)
end

function Armory.ForgeEquipment(self: Class, equipmentName: string, sourceEquipmentId: string?)
    local recipe = Information.Crafting:GetRecipe(equipmentName, 1, "Armory Forge")
    assert(recipe, "This equipment has no forge recipe")
    -- Require Unit equipment to be indexed first
    local equipmentType = Information.Equipment:GetEquipmentType(equipmentName)
    if
        equipmentType == "Unit"
        and not recipe.EquipmentTransfer
        and not self.PlayerClass:HasIndex("Equipment", equipmentName)
    then
        self.PlayerClass:SendWarning(`You haven't indexed this equipment yet!`)
        return
    end

    local forgeSpriteReduction = self.PlayerClass:GetExpeditionUpgradeModifier({ "ForgeSpriteReduction" })
    if forgeSpriteReduction > 0 then
        recipe = TableUtils.Copy(recipe, true)

        for _, requirement in recipe.Requirements do
            if string.find(requirement.Asset, "Sprite") then
                requirement.Amount -= forgeSpriteReduction
                break
            end
        end
    end
    local result = Nodes.CRAFT_CUSTOM_RECIPE:InvokeSelf(self.Player, equipmentName, recipe, 1, sourceEquipmentId)
    if result and next(result) then
        self.PlayerClass:SendDefault("Success!")
    end
    return result
end

function Armory.ScrapEquipment(self: Class, equipmentIds: { [string]: true })
    return self.PlayerClass:ScrapEquipments(equipmentIds)
end

return Armory
