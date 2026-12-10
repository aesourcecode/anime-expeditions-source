local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

-- A layout definition for the existing FilterSelection prompt and Filters button. The
-- supplied inventory keeps story options independent of live player data.
return function(scope: Fusion.Scope, props)
    local scope = innerScope(scope, Fusion, State)

    local rarities = scope:Computed(function(use)
        local inventory = use(props.CosmeticInventory) or {}
        local slotId = use(props.CosmeticSlotId)
        local available = {}
        local output = {}

        for _, item in inventory do
            if not item.SlotIds or not item.SlotIds[slotId] then
                continue
            end
            if item.Amount ~= nil and item.Amount <= 0 then
                continue
            end
            local info = Dependencies.Information:GetAsset(item.Asset) or {}
            if info.Rarity then
                available[info.Rarity] = true
            end
        end
        for _, rarity in Dependencies.Information.OrderedRarities do
            if available[rarity] then
                table.insert(output, rarity)
            end
        end
        return output
    end)
    local extraOptions = scope:Computed(function(use)
        local output = { "Equipped", "Favorited", "Locked" }
        if use(props.CosmeticAssetType) == "Unit" then
            table.insert(output, "Shiny")
        end
        return output
    end)

    return {
        SortBy = {
            DisplayName = "Sorter",
            Sorter = true,
            Values = { "DisplayName", "Rarity", "Newest", "Oldest" },
            DisplayNames = { DisplayName = "Name" },
            LayoutOrder = 1
        },
        Rarity = {
            DisplayName = "Rarity",
            Values = rarities,
            MaxSelections = math.huge,
            LayoutOrder = 2
        },
        Extra = {
            DisplayName = "Extra",
            Values = extraOptions,
            Icons = {
                Favorited = Images.Icons_26px.Star,
                Locked = Images.Icons_26px.Locked,
                Shiny = Images.Icons_26px.Shiny
            },
            Gradients = {
                Favorited = Colors.Gradients.BrightYellow,
                Locked = Colors.Gradients.White,
                Shiny = Colors.Gradients.Gem
            },
            MaxSelections = math.huge,
            LayoutOrder = 3
        }
    }
end
