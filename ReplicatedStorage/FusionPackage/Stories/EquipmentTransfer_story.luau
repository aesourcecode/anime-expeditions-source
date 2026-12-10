local Package = script:FindFirstAncestor("FusionPackage")

local EquipmentTransferSelection = require(Package.Components.Prompts.EquipmentTransferSelection)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

return function(target, parentScope)
    local scope = if parentScope then parentScope:innerScope(Fusion, State) else Fusion:scoped(State)
    local inventory = scope:Value({
        PreviewHairBellsA = {
            Asset = "KenpachiEquipment",
            Stats = { { Type = 1, Value = 0.9 }, { Type = 1, Value = 0.65 } }
        },
        PreviewHairBellsB = {
            Asset = "KenpachiEquipment",
            Stats = { { Type = 1, Value = 0.25 }, { Type = 1, Value = 0.4 } }
        }
    })
    local selection = scope:Value("PreviewHairBellsA")

    -- Native prompts own their ScreenGui; this story never writes
    -- Dependencies.PlayerData.
    EquipmentTransferSelection(scope, {
        SourceAsset = "KenpachiEquipment",
        ResultAsset = "KenpachiEquipment2",
        InventoryData = inventory,
        Selection = selection,

        OnSelect = function(id)
            print(`Equipment transfer preview selected {id}; no craft request sent`)
        end
    })

    return function()
        scope:doCleanup()
    end
end
