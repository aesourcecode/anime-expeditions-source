local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local isInternalAllowed = RunService:IsStudio() or Dependencies.Information:IsTestPlace()

local function processor(scope: Fusion.Scope, assetName: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State)

    -- debug.profilebegin("AssetInfoProcessor")
    local assetInfo = scope:KeyOf(Dependencies.Assets, assetName)
    local assetType = scope:KeyOf(assetInfo, "Type")
    local subType = scope:KeyOf(assetInfo, "SubType")

    local requiredUnit = scope:KeyOf(assetInfo, "Unit")
    local rarity = scope:KeyOf(assetInfo, "Rarity")
    local image = scope:Fallback(scope:KeyOf(assetInfo, "Icon"), scope:KeyOf(assetInfo, "Image"))
    local displayName = scope:Computed(function(use)
        local assetInfo = use(assetInfo)
        local assetName = use(assetName)

        if assetInfo and assetInfo.DisplayName then
            return assetInfo.DisplayName
        end
        if isInternalAllowed then
            return assetName
        end
    end)

    local states = {
        Asset = assetName,
        Info = assetInfo,
        Image = image,
        Icon = image,
        IconShine = scope:KeyOf(assetInfo, "IconShine"),
        IsLimited = scope:KeyOf(assetInfo, "Limited"),

        Name = displayName,
        DisplayName = displayName,
        Description = scope:KeyOf(assetInfo, "Description"),
        Rarity = rarity,
        Type = assetType,
        SubType = subType,
        DisplayType = scope:Switch(assetType)(Constants.AssetTypeDisplayNames, assetType),
        DisplaySubType = scope:Switch(subType)(Constants.AssetTypeDisplayNames, subType),
        RequiredUnit = requiredUnit,
        IsUnitRequired = scope:IsValid(requiredUnit),

        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.White),
        AssetGradient = scope:Fallback(scope:KeyOf(assetInfo, "Gradient"), Colors.Gradients.SolidWhite),
        InventoryLimit = scope:KeyOf(assetInfo, "InventoryLimit"),
        Owned = scope:KeyOf(assetInfo, "Owned"),

        ViewportOffset = scope:Computed(function(use)
            local assetInfo = use(assetInfo)
            return assetInfo and assetInfo.ViewportOffset
        end)
    }
    -- debug.profileend()
    return states
end

export type State = typeof(processor())
return processor
