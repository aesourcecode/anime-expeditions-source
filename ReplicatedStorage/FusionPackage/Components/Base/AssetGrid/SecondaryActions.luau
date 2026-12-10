local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

const UNIT_EQUIPPABLE = {
    Skin = true,
    Equipment = true,
    Accessory = true
}
const QUICK_SELLABLE = {
    Skin = true,
    Equipment = true,
    Accessory = true,
    Portal = true
}

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    EmoteWheelPrompt = require(Package.Components.Prompts.EmoteWheel),
    MountWheelPrompt = require(Package.Components.Prompts.MountWheel),
    ViewAssetPrompt = require(Package.Components.Prompts.ViewAsset),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    AugmentPortalPrompt = require(Package.Components.Prompts.AugmentPortal),
    PortalSettingsPrompt = require(Package.Components.Prompts.PortalSettings),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
}

export type Properties = Block.Properties & AssetDataProcessor.Properties & {
    AssetType: Fusion.UsedAs<string>?,
    AssetStates: AssetDataProcessor.State,
    SellModeAllowed: boolean?,
    OnSelectUnit: ((...any) -> ())?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 52, 1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    VerticalFlex = Enum.UIFlexAlignment.Fill,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local assetType = scope:Fallback(props.AssetType, assetStates.Type)
    local typeInfo = scope:KeyOf(Dependencies.Information.AssetTypes, assetType)
    local isSellModeEnabled = scope:GetState("SellMode", false)

    local equippedValue = scope:KeyOf(assetStates.Data, "Equipped")
    local isUnitEquippable = scope:Switch(assetType)(UNIT_EQUIPPABLE)
    local isQuickSellEnabled = scope:Switch(assetType)(QUICK_SELLABLE)

    local isEquipped = scope:IsValid(equippedValue)
    local isLockAllowed = scope:KeyOf(typeInfo, "LockAllowed")
    local isFavoriteAllowed = scope:KeyOf(typeInfo, "FavoriteAllowed")
    local isSellable = scope:IsValid(scope:KeyOf(typeInfo, "SellValues"))

    -- Functions
    local function promptSellAsset()
        local assetId = peek(assetStates.ID)
        local assetData = peek(assetStates.Data)
        local assetType = peek(assetType)
        local lowerType = string.lower(assetType)

        scope:ConfirmationPrompt({
            Title = "Sell Confirmation",
            Text = `Are you sure you would like to sell this {lowerType}?`,
            SubText = Utils.transparency(Utils.color(`You will PERMANENTLY lose this {lowerType}!`, Colors.Red), 0),
            DeclineText = `Sell {assetType}`,
            Icon = Images.Icons_26px.Trash,
            Assets = { assetData },
            StackOrder = 2,

            OnDecline = function()
                Actions.SellAsset(assetType, assetId)
            end,
            OnCancel = function() end
        })
    end
    local function promptEmoteWheel()
        scope:EmoteWheelPrompt({
            Editing = true,
            OnSelect = function(slotIndex: number)
                Actions.UnequipEmoteFromSlotIndex(slotIndex)
            end
        })
    end
    local function promptMountWheel()
        scope:MountWheelPrompt({
            Editing = true,
            OnSelect = function(slotIndex: number)
                Actions.UnequipMountFromSlotIndex(slotIndex)
            end
        })
    end
    local function promptViewAsset()
        scope:ViewAssetPrompt({
            AssetStates = assetStates
        })
    end
    local function selectEquippedUnit()
        if props.OnSelectUnit then
            props.OnSelectUnit(peek(equippedValue))
        end
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Favorite = scope:DarkGrayButton({
                Size = UDim2.fromScale(1, 1),
                Icon = Images.Icons_26px.Star,
                Gradient = Colors.Gradients.BrightYellow,
                Selected = assetStates.Favorited,
                Disabled = scope:Computed(function(use)
                    return not use(assetStates.HasAsset) or not use(isFavoriteAllowed)
                end),

                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                [Keys.Tooltip] = scope:Switch(assetStates.Favorited)({
                    Default = scope:Output(string.format, "Favorite %s", assetType),
                    [true] = scope:Output(string.format, "Unfavorite %s", assetType)
                }),
                [OnEvent("Activated")] = function()
                    Actions.FavoriteAsset(peek(assetType), peek(assetStates.ID))
                end
            }),
            Lock = scope:DarkGrayButton({
                Size = UDim2.fromScale(1, 1),
                Icon = scope:Switch(assetStates.Locked)({
                    Default = Images.Icons_26px.Unlocked,
                    [true] = Images.Icons_26px.Locked
                }),
                Gradient = Colors.Gradients.Green,
                Selected = assetStates.Locked,
                Disabled = scope:Computed(function(use)
                    return not use(assetStates.HasAsset) or not use(isLockAllowed)
                end),
                LayoutOrder = 10,

                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                [Keys.Tooltip] = scope:Switch(assetStates.Locked)({
                    Default = scope:Output(string.format, "Lock %s", assetType),
                    [true] = scope:Output(string.format, "Unlock %s", assetType)
                }),
                [OnEvent("Activated")] = function()
                    Actions.LockAsset(peek(assetType), peek(assetStates.ID))
                end
            }),
            EquippedUnit = scope:Computed(function(use, scope: typeof(scope))
                if not use(isUnitEquippable) then
                    return
                end

                return scope:DarkGrayButton({
                    Size = UDim2.fromScale(1, 1),
                    Icon = Images.Icons_26px.Person,
                    Gradient = Colors.Gradients.BrightPurple,
                    Disabled = scope:Not(isEquipped),
                    LayoutOrder = 30,

                    [Keys.Tooltip] = "Select Equipped Unit",
                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    [OnEvent("Activated")] = selectEquippedUnit
                })
            end),
            EmoteWheel = scope:Computed(function(use, scope: typeof(scope))
                if use(assetType) ~= "Emote" then
                    return
                end

                return scope:DarkGrayButton({
                    Size = UDim2.fromScale(1, 1),
                    Icon = Images.Icons_26px.Settings,
                    Gradient = Colors.Gradients.BrightBlue,
                    LayoutOrder = 40,

                    [Keys.Tooltip] = "Edit Emote Wheel",
                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    [OnEvent("Activated")] = promptEmoteWheel
                })
            end),
            MountWheel = scope:Computed(function(use, scope: typeof(scope))
                if use(assetType) ~= "Mount" then
                    return
                end

                return scope:DarkGrayButton({
                    Size = UDim2.fromScale(1, 1),
                    Icon = Images.Icons_26px.Settings,
                    Gradient = Colors.Gradients.BrightBlue,
                    LayoutOrder = 40,

                    [Keys.Tooltip] = "Edit Mount Wheel",
                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    [OnEvent("Activated")] = promptMountWheel
                })
            end),
            ViewAsset = scope:DarkGrayButton({
                Size = UDim2.fromScale(1, 1),
                Icon = Images.Icons_26px.Eye,
                Gradient = Colors.Gradients.Grey,
                Disabled = scope:Computed(function(use)
                    return not use(assetStates.HasAsset) or use(Shared.IsInGame)
                end),
                LayoutOrder = 80,

                [Keys.Tooltip] = scope:Output(string.format, "View %s", assetStates.DisplayType),
                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                [OnEvent("Activated")] = promptViewAsset,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.None
                    }
                }
            }),
            Obtainments = scope:DarkGrayButton({
                Size = UDim2.fromScale(1, 1),
                Icon = Images.Icons_26px.Search,
                Gradient = Colors.Gradients.Grey,
                LayoutOrder = 90,

                [Keys.Tooltip] = "View Obtainments",
                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                [OnEvent("Activated")] = function()
                    Actions.PromptObtainments(peek(assetStates.Asset), peek(assetStates.Data))
                end,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.None
                    }
                }
            }),
            Sell = scope:DarkGrayButton({
                Size = UDim2.fromScale(1, 1),
                Icon = Images.Icons_26px.Trash,
                Gradient = Colors.Gradients.BrightRed,
                Selected = isSellModeEnabled,
                Disabled = scope:Computed(function(use)
                    return not use(assetStates.HasAsset) or not use(isSellable)
                end),
                LayoutOrder = 100,

                [Keys.Tooltip] = scope:Output(string.format, "Sell %s", assetType),
                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                [OnEvent("Activated")] = function()
                    if props.SellModeAllowed and peek(isQuickSellEnabled) then
                        Actions.ToggleSellMode()
                    else
                        promptSellAsset()
                    end
                end,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.None
                    }
                }
            }),

            Portal = scope:Computed(function(use, scope: typeof(scope))
                if use(assetType) ~= "Portal" then
                    return
                end

                -- States
                local portalStates = scope:PortalProcessor(assetStates)
                local _mapStates = scope:QueueDataProcessor(portalStates.QueueData)
                local Portals = Dependencies.Information.Portals

                -- Functions
                local function promptAugmentPortal()
                    scope:AugmentPortalPrompt({
                        PortalStates = portalStates
                    })
                end
                local function promptPortalSettings()
                    scope:PortalSettingsPrompt({
                        PortalStates = portalStates
                    })
                end

                return {
                    scope:DarkGrayButton({
                        Size = UDim2.fromScale(1, 1),
                        Icon = Images.Icons_26px.PortalAugment,
                        Gradient = Colors.Gradients.TraitReroll,
                        Disabled = scope:Computed(function(use)
                            return not use(assetStates.HasAsset) or not use(portalStates.IsAugmentable)
                        end),
                        LayoutOrder = -10,

                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [Keys.Tooltip] = "Augment Portal",
                        [OnEvent("Activated")] = promptAugmentPortal
                    }),
                    scope:DarkGrayButton({
                        Size = UDim2.fromScale(1, 1),
                        Icon = Images.Icons_26px.Settings,
                        Gradient = Colors.Gradients.Portal,
                        Disabled = scope:Computed(function(use)
                            return not use(assetStates.HasAsset)
                        end),
                        LayoutOrder = -9,

                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [Keys.Tooltip] = scope:Output(string.format, "%s Settings", portalStates.DisplayName),
                        [OnEvent("Activated")] = promptPortalSettings
                    })
                }
            end)
        }
    }))
end
