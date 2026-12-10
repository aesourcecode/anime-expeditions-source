local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    EmoteWheelPrompt = require(Package.Components.Prompts.EmoteWheel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

export type Properties = StyledBlock.Properties & AssetDataProcessor.Properties & {
    EquippingUnitID: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideActions: Fusion.UsedAs<boolean>?
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8)
}

-- // Asset Functions
type Scope = Fusion.Scope<typeof(Fusion) & typeof(State) & typeof(Components)>
type FunctionProperties = Properties & {
    AssetStates: AssetDataProcessor.State,
    EquippedAssetStates: AssetDataProcessor.State,
    EquippingUnitStates: UnitProcessor.State,
    RequiredUnitStates: UnitProcessor.State
}

local function promptUnequipConfirmation(scope: Scope, props: FunctionProperties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates = props.AssetStates
    local equippedUnitStates = props.EquippedUnitStates
    local name = Utils.transparency(Utils.weight(peek(equippedUnitStates.Name), "ExtraBold"), 0)
    local thread = coroutine.running()

    scope:ConfirmationPrompt({
        Title = "Unequip Confirmation",
        Text = `Are you sure you would like to unequip this from {name}?`,
        DeclineText = "Unequip",
        Icon = Images.Icons_26px.Change,
        UnitID = assetStates.EquippedID,
        StackOrder = 2,

        OnDecline = function()
            coroutine.resume(thread, true)
        end,
        OnCancel = function()
            coroutine.resume(thread)
        end
    })
    return coroutine.yield(thread)
end

local EquipFunctions = {
    Emote = function(scope: Scope, props: FunctionProperties)
        local assetStates = props.AssetStates

        if peek(assetStates.Equipped) then
            Actions.UnequipEmoteFromSlotIndex(peek(assetStates.EquippedIndex))
        else
            scope:EmoteWheelPrompt({
                Equipping = true,
                OnSelect = function(slotIndex: number)
                    Actions.EquipEmote(peek(assetStates.Asset), slotIndex)
                end
            })
        end
    end,
    Mount = function(scope: Scope, props: FunctionProperties)
        local assetStates = props.AssetStates

        if peek(assetStates.Equipped) then
            Actions.UnequipMountFromSlotIndex(peek(assetStates.EquippedIndex))
        else
            scope:MountWheelPrompt({
                Equipping = true,
                OnSelect = function(slotIndex: number)
                    Actions.EquipMount(peek(assetStates.ID), slotIndex)
                end
            })
        end
    end,
    Equipment = function(scope: Scope, props: FunctionProperties)
        local assetStates = props.AssetStates
        local equippingUnitStates = props.EquippingUnitStates

        local unitId = peek(equippingUnitStates.ID)
        if unitId then
            local isEquipped = peek(assetStates.Equipped)
            local equippedUnitId = peek(assetStates.EquippedID)

            if isEquipped and equippedUnitId ~= unitId then
                local isConfirmed = promptUnequipConfirmation()
                if not isConfirmed then
                    return
                end
            end
            Actions.EquipEquipment(peek(props.ID), unitId, peek(props.EquippingSlotIndex))
        else
            local requiredUnit = peek(assetStates.RequiredUnit)
            local unitId = Actions.PromptUnitSelection("Edit Equipment", {
                Asset = requiredUnit
            })
            if not unitId then
                return
            end

            local UnitEquipmentPrompt = require(Package.Components.Prompts.UnitEquipment)
            UnitEquipmentPrompt(scope, {
                UnitID = unitId,
                SelectedID = peek(assetStates.ID),
                SelectedCategory = "Equipment"
            })
        end
    end,
    Skin = function(scope: Scope, props: FunctionProperties)
        local assetStates = props.AssetStates
        local equippingUnitStates = props.EquippingUnitStates

        local requiredUnit = peek(assetStates.RequiredUnit)
        local unitId = peek(equippingUnitStates.ID)
            or Actions.PromptUnitSelection("Equip Skin", requiredUnit and { Asset = requiredUnit })
        if not unitId then
            return
        end

        local isEquipped = peek(assetStates.Equipped)
        local equippedUnitId = peek(assetStates.EquippedID)

        if isEquipped and equippedUnitId ~= unitId then
            local isConfirmed = promptUnequipConfirmation()
            if not isConfirmed then
                return
            end
        end
        Actions.EquipSkin(unitId, peek(props.ID))
    end
}
local UseFunctions = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates = scope:AssetDataProcessor(props)
    local isAssetSelected = scope:IsValid(assetStates.Asset)
    local hasDescription = scope:IsValid(assetStates.Description)

    local equipFunction = scope:Switch(assetStates.Type)(EquipFunctions)
    local useFunction = scope:Switch(assetStates.Type)(UseFunctions)

    local hasEquipFunction = scope:IsValid(equipFunction)
    local hasUseFunction = scope:IsValid(useFunction)
    local isEquipButtonVisible = scope:Or(hasEquipFunction, scope:Not(isAssetSelected))

    local equippedAssetStates = scope:AssetDataProcessor({
        ID = assetStates.EquippedID,
        AssetType = assetStates.EquippedType
    })
    local equippingUnitStates = scope:UnitProcessor({
        ID = props.EquippingUnitID
    })
    local requiredUnitStates = scope:UnitProcessor({
        Asset = assetStates.RequiredUnit
    })
    local displayedStats = {
        "MountSpeed"
    }
    local isUnitAllowed = scope:Or(
        scope:Not(isAssetSelected),
        scope:Not(assetStates.IsUnitRequired),
        scope:IsEqual(requiredUnitStates.Asset, equippingUnitStates.Asset)
    )

    -- Styling
    local intro = scope:Intro(8)
    local component = scope:Value()
    local _inputPosition = scope:Spring(scope:InputPosition(component), 60)

    local gradient = scope:Switch(isAssetSelected)({
        [false] = props.Gradient,
        [true] = assetStates.Gradient
    })
    scope:Observer(assetStates.Asset):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function promptEmoteWheel()
        scope:EmoteWheelPrompt({
            Editing = true,
            OnSelect = function(slotIndex: number)
                Actions.UnequipEmoteFromSlotIndex(slotIndex)
            end
        })
    end

    return component:set(scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PreviewWindow({
                SubHeaderText = scope:Switch(isAssetSelected)({
                    [true] = scope:Output(string.format, "%s %s", assetStates.Rarity, assetStates.DisplayType)
                }),
                HeaderText = assetStates.Name,
                Gradient = gradient,
                ZIndex = -10,

                Styling = {
                    props.Styling,

                    Model = scope:ModelDisplay({
                        Size = UDim2.fromScale(1.5, 1),
                        Position = UDim2.fromScale(0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0),
                        Model = assetStates.Model,
                        CameraDistance = 4,
                        RotationOffset = 0,
                        CameraOffset = assetStates.CameraOffset,
                        ImageTransparency = scope:Lerp(1, props.ImageTransparency or 0, intro),
                        ShadowTransparency = scope:Lerp(1, 0, intro),
                        ZIndex = 90
                    })
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Description = scope:Computed(function(use, scope: typeof(scope))
                if use(hasDescription) then
                    return scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 25,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = assetStates.Description,
                                TextSize = 18,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true
                            })
                        },
                        Styling = {
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius - UDim.new(0, 2)
                            })
                        }
                    })
                end
            end),
            Stats = scope:ForPairs(scope:StableKeys(displayedStats), function(use, scope: typeof(scope), index: number)
                local statName = scope:KeyOf(displayedStats, index)

                return index,
                    scope:DarkGrayLabel({
                        Label = statName,
                        Text = assetStates[statName],
                        LayoutOrder = 20 + index
                    })
            end),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(assetStates.Equipped) then
                    local isEquippedTo =
                        scope:Or(scope:IsValid(assetStates.EquippedID), scope:IsValid(assetStates.EquippedIndex))

                    return scope:DarkGrayLabel({
                        Label = scope:Switch(isEquippedTo)({
                            Default = "Equipped",
                            [true] = "Equipped To"
                        }),
                        Text = scope:Fallback(
                            equippedAssetStates.Name,
                            scope:Output(string.format, "Slot %s", assetStates.EquippedIndex)
                        ),
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4),
                        LayoutOrder = 90,

                        Content = scope:Icon_26px({
                            Icon = Images.Icons_26px.Check,
                            LayoutOrder = 100,

                            [Children] = scope:New "UIGradient" {
                                Color = Colors.Gradients.Green,
                                Rotation = 90
                            }
                        })
                    })
                end
            end),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideActions) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 100,

                        [Children] = {
                            Equip = scope:Computed(function(use, scope: typeof(scope))
                                if use(isEquipButtonVisible) then
                                    local text = scope:Computed(function(use, scope: typeof(scope))
                                        if use(isAssetSelected) == false then
                                            return "No Selection"
                                        end
                                        if use(isUnitAllowed) == false then
                                            return "Incorrect Unit"
                                        end
                                        if use(assetStates.Equipped) then
                                            return "Unequip"
                                        end
                                        return "Equip"
                                    end)

                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Gradient = scope:Switch(text)({
                                            Default = Colors.Gradients.Green,
                                            Unequip = Colors.Gradients.Red
                                        }),
                                        Text = text,
                                        Disabled = scope:Not(isUnitAllowed),
                                        TextSize = 22,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = equipFunction,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                end
                            end),
                            Use = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasUseFunction) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Gradient = Colors.Gradients.Green,
                                        Text = scope:Output(string.format, "Use %s", assetStates.SubType),
                                        Disabled = scope:Not(isAssetSelected),
                                        TextSize = 22,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = useFunction,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                end
                            end)
                        }
                    })
                end
            end)
        }
    })))
end
