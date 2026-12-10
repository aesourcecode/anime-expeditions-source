local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local peek = Fusion.peek
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    UnitInventoryRemake = require(script.Parent.UnitInventoryRemake),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

-- Mock inventory units grouped by rarity, so the control can pick a real owned unit
local unitIdsByRarity = {}
for unitId, unitData in peek(Dependencies.UnitData) or {} do
    local rarity = Dependencies.Information:GetAssetRarity(unitData.Asset)
    if not rarity then
        continue
    end
    unitIdsByRarity[rarity] = unitIdsByRarity[rarity] or {}
    table.insert(unitIdsByRarity[rarity], unitId)
end
for _, unitIds in unitIdsByRarity do
    table.sort(unitIds, function(a, b)
        return tonumber(a) < tonumber(b)
    end)
end

return {
    fusion = Fusion,
    controls = {
        SelectedRarity = UILabs.Choose({ "Mythic", "Secret", "Legendary", "Epic", "Rare" }, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local unitIds = unitIdsByRarity[use(props.controls.SelectedRarity)] or {}

                return scope:UnitInventoryRemake({
                    Selection = unitIds[1],
                    OnClose = function() end
                })
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
