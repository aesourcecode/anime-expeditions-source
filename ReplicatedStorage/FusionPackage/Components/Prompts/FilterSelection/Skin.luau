local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local skinInventory = Dependencies.SkinData
    local skinDict = scope:Computed(function(use, scope: typeof(scope))
        local skinInventory = use(skinInventory) or {}
        local output = {}

        for skinId, skinData in skinInventory do
            local skinData = use(skinData) or {}
            output[skinData.Asset] = true
        end
        return output
    end)
    local skinUnits = scope:Computed(function(use, scope: typeof(scope))
        local Skins = Dependencies.Information.Skins
        local skinDict = use(skinDict) or {}
        local output = {}

        for skinName in skinDict do
            local skinInfo = use(Skins[skinName]) or {}
            for _, unitName in Dependencies.Information:GetAllowedUnits(skinInfo.Unit) do
                output[unitName] = { Asset = unitName }
            end
        end
        return output
    end)

    return {
        Unit = { -- EquippingUnit
            DisplayName = "Required Unit",
            Values = skinUnits,
            Type = "AssetSelection",
            LayoutOrder = 1
        },
        Rarity = {
            DisplayName = "Rarity",
            Values = Dependencies.Information.OrderedRarities,
            MaxSelections = math.huge,
            LayoutOrder = 2
        },
        Extra = {
            DisplayName = "Extra",
            Values = { "Locked", "Favorited" },
            Icons = {
                Favorited = Images.Icons_26px.Star,
                Locked = Images.Icons_26px.Locked
            },
            Gradients = {
                Favorited = Colors.Gradients.BrightYellow,
                Locked = Colors.Gradients.White
            },
            MaxSelections = math.huge,
            LayoutOrder = 4
        }
    }
end
