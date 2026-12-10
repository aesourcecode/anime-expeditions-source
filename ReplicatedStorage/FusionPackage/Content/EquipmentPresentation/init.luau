-- Equipment presentation is selected by the sheet-authored rarity.
local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local definitions = {}
for _, child in script:GetChildren() do
    if child:IsA("ModuleScript") then
        definitions[child.Name] = table.freeze(require(child))
    end
end

local Presentation = {}
function Presentation.GetByRarity(rarity: string?)
    return rarity and definitions[rarity] or nil
end

function Presentation.Get(asset: string?)
    if not asset then
        return nil
    end
    local info = Dependencies.Information.Equipment:GetInfo(asset)
    return info and Presentation.GetByRarity(info.Rarity) or nil
end

function Presentation.FindEquipped(equipmentData: any, inventory: any?, readValue: ((any) -> any)?)
    if typeof(equipmentData) ~= "table" then
        return nil
    end
    local read = readValue or function(value)
        return value
    end
    for _, equipment in equipmentData do
        local equipment = read(equipment)
        if typeof(equipment) == "string" then
            equipment = inventory and read(inventory[equipment])
        end
        if typeof(equipment) ~= "table" then
            continue
        end
        local definition = Presentation.Get(read(equipment.Asset))
        if definition then
            return definition
        end
    end
    return nil
end

return table.freeze(Presentation)
