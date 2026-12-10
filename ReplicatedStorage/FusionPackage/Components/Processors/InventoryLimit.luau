local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    [any]: any
}

local function processor(scope: Fusion.Scope, inventoryType: Fusion.UsedAs<"Unit" | "Skin" | "Equipment">)
    local scope = innerScope(scope, Fusion, State)

    local inventoryExpansions = scope:KeyOf(Dependencies.PlayerData, "InventoryExpansions")
    local expansions = scope:KeyOf(inventoryExpansions, inventoryType)
    local inventoryKey = scope:Output(string.format, "%sData", inventoryType)
    local usedLimit = scope:KeyOf(Shared.InventorySizes, inventoryType)

    local limitInfo = scope:KeyOf(Dependencies.Information.AssetTypes, inventoryType, "InventoryLimit")
    local baseLimit = scope:KeyOf(limitInfo, "Limit")
    local maxLimit = scope:KeyOf(limitInfo, "MaxLimit")
    local slotCost = scope:KeyOf(limitInfo, "SlotCost")
    local slotCurrency = scope:KeyOf(limitInfo, "SlotCurrency")
    local canBypassLimit = scope:KeyOf(limitInfo, "CanBypassLimit")

    -- Only counts expansions
    local expandedLimit = scope:Computed(function(use, scope: typeof(scope))
        local baseLimit = use(baseLimit) or math.huge
        local expansions = use(expansions) or 0
        return baseLimit + expansions
    end)

    -- Includes gamepasses TODO
    local currentLimit = scope:Computed(function(use, scope: typeof(scope))
        local baseLimit = use(baseLimit) or math.huge
        local expansions = use(expansions) or 0
        return baseLimit + expansions
    end)

    local limitReached = scope:Computed(function(use, scope: typeof(scope))
        if use(canBypassLimit) then
            return false
        else
            local currentLimit = use(currentLimit) or math.huge
            local usedLimit = use(usedLimit) or 0
            return usedLimit >= currentLimit
        end
    end)

    return {
        HasLimit = scope:IsValid(limitInfo),
        Limit = currentLimit,
        MaxLimit = maxLimit,
        UsedLimit = usedLimit,
        ExpandedLimit = expandedLimit,
        Expansions = expansions,
        InventoryKey = inventoryKey,
        InventoryType = inventoryType,
        AssetType = inventoryType,
        HasSpace = scope:IsLessThan(usedLimit, currentLimit),
        LimitReached = limitReached,

        SlotCost = slotCost,
        SlotCurrency = slotCurrency
    }
end

export type State = typeof(processor())
return processor
