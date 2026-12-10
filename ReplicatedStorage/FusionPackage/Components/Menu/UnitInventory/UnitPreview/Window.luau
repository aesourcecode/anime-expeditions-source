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
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Button = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackOutlineBlock = require(Package.Components.Base.StyledBlock.BlackOutline),
    Container = require(Package.Components.Base.Container),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    StatusEffectIcon = require(Package.Components.Icons.StatusEffect),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    StatIconLabel = require(Package.Components.Labels.StyledIconLabel.Stat),
    TraitIconLabel = require(Package.Components.Labels.StyledIconLabel.Trait),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    AscensionIconLabel = require(Package.Components.Labels.StyledIconLabel.Ascension),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    UnitStatusEffectsProcessor = require(Package.Components.Processors.Asset.UnitStatusEffects),
    UnitCostEfficiency = require(Package.Components.Processors.Asset.UnitCostEfficiency),
    UnitPassivesPrompt = require(Package.Components.Prompts.UnitPassives),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    TraitLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.TraitLabel),
    StatsWindow = require(Package.Components.Menu.UnitInventory.StatsWindow)
}

export type Properties = StyledBlock.Properties & {
    UnitStates: UnitProcessor.State & UnitStatsProcessor.State,
    Passives: Fusion.UsedAs<{}>?,
    Abilities: Fusion.UsedAs<{}>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CameraDistance: Fusion.UsedAs<number>?,
    CameraOffset: Fusion.UsedAs<Vector3>?,
    CornerRadius: Fusion.UsedAs<UDim>?,

    SelectedSlot: Fusion.UsedAs<{ Type: string, Index: number }>?,
    DisplaySlotsWhenExpanded: Fusion.UsedAs<boolean>?,
    HideActions: Fusion.UsedAs<boolean>?,
    OnSlotActivated: ((slotType: string, index: number?, assetId: string?) -> ())?,
    OnUnequipEquipment: ((equipmentId: string) -> ())?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates: UnitProcessor.State = props.UnitStates
    local statusEffects = scope:UnitStatusEffectsProcessor({
        Asset = unitStates.Asset,
        Data = unitStates.Data,
        Upgrade = unitStates.Upgrade,
        UpgradeOffset = unitStates.UpgradeOffset
    })

    local selectedSlotType = scope:KeyOf(props.SelectedSlot, "Type")
    local selectedSlotIndex = scope:KeyOf(props.SelectedSlot, "Index")
    local hasStatusEffects = scope:IsFilled(statusEffects)
    local isStatsExpanded = scope:Value(false)

    local hasSubTrait = scope:Computed(function(use)
        local unitData = use(unitStates.Data)
        return unitData and (unitData.Trait ~= nil or unitData.SubTrait ~= nil)
    end)

    -- Styling
    local intro = scope:Intro(8)
    local component = scope:Value()
    local deviceScale = scope:DeviceScale()

    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = scope:Switch(unitStates.HasUnit)({
        [false] = props.Gradient,
        [true] = unitStates.Gradient
    })
    local cameraOffset = props.CameraOffset or Vector3.zero
    local initialCameraOffset = scope:Computed(function(use, scope: typeof(scope))
        local cameraOffset = use(cameraOffset) or Vector3.zero
        return cameraOffset + Vector3.new(0, 0.25, 0)
    end)

    scope:Observer(unitStates.ID):onChange(function()
        intro:setPosition(0)
    end)

    local function onSlotActivated(...)
        if props.OnSlotActivated then
            props.OnSlotActivated(...)
        end
    end
    local function onUnequipAsset(assetType: string, ...)
        if props.OnUnequipEquipment then
            Actions.UnequipAsset(assetType, ...)
        end
    end
    local function promptViewUnitPassives()
        scope:UnitPassivesPrompt({
            Passives = props.Passives,
            Abilities = props.Abilities,
            UnitStates = unitStates,
            StackOrder = 20
        })
    end
    local function swapSubTrait()
        Actions.FireNode("UNIT_SWAP_TRAIT", "Request", peek(unitStates.ID))
    end

    return component:set(scope:PreviewWindow(Utils.merge(props, {
        SubHeaderText = scope:Computed(function(use, scope: typeof(scope))
            local rarity = use(unitStates.Rarity)
            if rarity then
                return `{rarity} Unit`
            end
        end),
        HeaderText = unitStates.Name,
        Gradient = gradient,

        HeaderContent = {
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideActions) then
                    local hasPassives = scope:IsFilled(props.Passives)
                    local hasAbilities = scope:IsFilled(props.Abilities)
                    local hasPassiveOrAbility = scope:Or(hasPassives, hasAbilities)

                    return scope:DarkGrayButton({
                        Size = UDim2.fromOffset(52, 52),
                        Icon = Images.Icons_26px.Stats,
                        Disabled = scope:Not(hasPassiveOrAbility),
                        LayoutOrder = 100,

                        [Keys.Tooltip] = "Passives & Abilities",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                        [OnEvent("Activated")] = promptViewUnitPassives
                    })
                end
            end)
        },
        Content = {
            props.Content,

            scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.HasUnit) then
                    return {
                        scope:Container({
                            Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                -- Manually setting block height because AutomaticSize is
                                -- bugging out :(
                                local absoluteContentSize = scope:Value()

                                return scope:Block({
                                    Size = scope:Computed(function(use)
                                        local absoluteContentSize = use(absoluteContentSize) or Vector2.zero
                                        local deviceScale = use(deviceScale)
                                        return UDim2.new(1, 0, 0, absoluteContentSize.Y / deviceScale)
                                    end),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 8),
                                    Wraps = true,
                                    LayoutOrder = -10,

                                    [Out("AbsoluteContentSize")] = absoluteContentSize,

                                    [Children] = content
                                })
                            end,
                            Content = {
                                scope:ForPairs(
                                    { "Element", "Archetype", "PlacementLimit" },
                                    function(use, scope: typeof(scope), index: number, stat: string)
                                        local gradient =
                                            scope:Switch(unitStates[stat])(Colors.Gradients, Colors.Gradients.LightGrey)
                                        local icon = Images.Icons_26px[stat]
                                            or scope:Computed(function(use)
                                                local value = use(unitStates[stat])
                                                return Images.Icons_26px[value]
                                                    or (stat == "Element" and Images.ElementIcons[value] or nil)
                                            end)
                                        local hasIcon = scope:IsValid(icon)

                                        return index,
                                            scope:StatIconLabel({
                                                Stat = stat,
                                                Value = unitStates[stat],
                                                Icon = icon,
                                                Gradient = gradient,
                                                TextTransparency = 0.25,
                                                LayoutOrder = index,
                                                Visible = hasIcon,
                                                HideLabel = true,

                                                StyledBlockConstructor = Components.BlackOutlineBlock
                                            })
                                    end
                                ),
                                Shiny = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Shiny) then
                                        return scope:ShinyIconLabel({
                                            AssetType = unitStates.Type,
                                            LayoutOrder = 5
                                        })
                                    end
                                end),
                                Limited = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.IsLimited) then
                                        return scope:LimitedIconLabel({
                                            AssetType = unitStates.Type,
                                            ObtainedAt = unitStates.ObtainedAt,
                                            TextTransparency = 0.25,
                                            StyledBlockConstructor = Components.BlackOutlineBlock,
                                            LayoutOrder = 4
                                        })
                                    end
                                end)
                            }
                        }),
                        scope:Container({
                            Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                return scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    -- FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    Wraps = true,
                                    LayoutOrder = 10,

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 1),

                                    [Children] = content
                                })
                            end,
                            Content = {
                                Ascensions = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Rarity) == "Mythic" then
                                        return scope:AscensionIconLabel({
                                            Size = UDim2.fromOffset(0, 28),
                                            Ascension = unitStates.Ascension,
                                            LayoutOrder = 10,

                                            [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                        })
                                    end
                                end),
                                Trait = scope:Container({
                                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                        return scope:Block({
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 8),

                                            [Children] = content
                                        })
                                    end,

                                    Content = {
                                        Trait = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(unitStates.HasTrait) then
                                                return
                                            end

                                            return scope:TraitIconLabel({
                                                Trait = unitStates.Trait,
                                                HasTooltip = true,

                                                [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                            })
                                        end),
                                        SwapSubTrait = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(hasSubTrait) then
                                                return
                                            end

                                            return scope:StyledIconLabel({
                                                Icon = Images.Icons_26px.Swap,
                                                Theme = "FutureGray",
                                                PaddingRight = UDim.new(0, 8),
                                                LayoutOrder = 10,

                                                Styling = {
                                                    scope:Button({
                                                        Size = UDim2.fromScale(1, 1),

                                                        [Keys.Tooltip] = "Swap Trait Slots",
                                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                        [OnEvent("Activated")] = swapSubTrait
                                                    })
                                                }
                                            })
                                        end)
                                    }
                                })
                            }
                        }),
                        Icons = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 4),
                            Wraps = true,
                            LayoutOrder = 15,

                            [Children] = {
                                Type = scope:Block({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 4),
                                    Wraps = true,

                                    [Children] = {
                                        StatusEffects = scope:Computed(function(use, scope: typeof(scope))
                                            if use(hasStatusEffects) then
                                                return scope:ForPairs(statusEffects, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    key: string,
                                                    states
                                                )
                                                    return key,
                                                        scope:StatusEffectIcon({
                                                            Size = UDim2.fromOffset(32, 32),
                                                            StatusEffectStates = states,
                                                            LayoutOrder = 30,

                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                                        })
                                                end)
                                            end
                                        end)
                                    }
                                })
                            }
                        }),
                        Slots = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 80,
                            ZIndex = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                Content = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isStatsExpanded) and not use(props.DisplaySlotsWhenExpanded) then
                                        return
                                    end

                                    local equipmentSlots = scope:ForPairs(unitStates.EquipmentSlotStableKeys, function(
                                        use,
                                        scope: typeof(scope),
                                        index: number
                                    )
                                        local equipmentId = scope:KeyOf(unitStates.Equipment, tostring(index))
                                        local equipmentData = scope:Fallback(
                                            scope:KeyOf(unitStates.EquipmentData, tostring(index)),
                                            scope:KeyOf(unitStates.PlayerData, "EquipmentData", equipmentId),
                                            scope:KeyOf(Dependencies.EquipmentData, equipmentId)
                                        )
                                        local slotType = scope:KeyOf(unitStates.EquipmentSlotTypes, index)

                                        local hasEquipment = scope:IsValid(equipmentId)
                                        local isSelected = scope:And(
                                            scope:IsEqual(selectedSlotType, "Equipment"),
                                            scope:IsEqual(selectedSlotIndex, index)
                                        )

                                        return index,
                                            scope:Slot({
                                                Size = UDim2.fromOffset(56, 56),
                                                Data = equipmentData,
                                                EquipmentType = slotType,
                                                Selected = isSelected,
                                                Outlined = isSelected,
                                                AssetType = "Equipment",
                                                DisplayType = "Textless",
                                                LayoutOrder = index,

                                                [Keys.TooltipPosition] = scope:Switch(hasEquipment)({
                                                    [false] = Vector2.new(0.5, 0)
                                                }),
                                                [Keys.Tooltip] = scope:Switch(hasEquipment)({
                                                    [false] = scope:Switch(slotType)({
                                                        Default = "Equipment Slot",
                                                        Unit = "Unit Equipment Slot"
                                                    })
                                                }),

                                                [OnEvent("Activated")] = function()
                                                    onSlotActivated("Equipment", index, peek(equipmentId))
                                                end,
                                                [OnEvent("MouseButton2Click")] = function()
                                                    local equipmentId = peek(equipmentId)
                                                    if equipmentId then
                                                        onUnequipAsset("Equipment", equipmentId)
                                                    end
                                                end
                                            })
                                    end)

                                    return {
                                        Navigation = scope:Computed(function(use, scope: typeof(scope))
                                            if use(Shared.UINavigation) ~= "EquipEquipment" then
                                                return
                                            end
                                            if
                                                use(selectedSlotIndex) ~= nil
                                                and use(selectedSlotType) == "Equipment"
                                            then
                                                return
                                            end

                                            scope:HighlightInput({
                                                GuiObjects = equipmentSlots
                                            })
                                        end),
                                        Equipment = scope:Block({
                                            Size = UDim2.fromScale(0, 1),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                            Padding = UDim.new(0, 4),
                                            -- Active = true,
                                            LayoutOrder = 10,

                                            [Children] = equipmentSlots
                                        }),
                                        Left = scope:Block({
                                            Size = UDim2.fromScale(0, 1),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                            Padding = UDim.new(0, 4),
                                            -- Active = true,

                                            [Children] = {
                                                Skin = scope:Computed(function(use, scope: typeof(scope))
                                                    local isSelected = scope:IsEqual(selectedSlotType, "Skin")
                                                    local hasSkinEquipped = scope:IsValid(unitStates.Skin)

                                                    return scope:Slot({
                                                        Size = UDim2.fromOffset(56, 56),
                                                        Data = unitStates.SkinData,
                                                        Selected = isSelected,
                                                        Outlined = isSelected,
                                                        AssetType = "Skin",
                                                        DisplayType = "Textless",

                                                        [Keys.TooltipPosition] = scope:Switch(hasSkinEquipped)({
                                                            [false] = Vector2.new(0.5, 0)
                                                        }),
                                                        [Keys.Tooltip] = scope:Switch(hasSkinEquipped)({
                                                            [false] = "Skin Slot"
                                                        }),

                                                        [OnEvent("Activated")] = function()
                                                            onSlotActivated("Skin", 1, peek(unitStates.EquippedSkinID))
                                                        end,
                                                        [OnEvent("MouseButton2Click")] = function()
                                                            local skinId = peek(unitStates.EquippedSkinID)
                                                            if skinId then
                                                                onUnequipAsset("Skin", skinId)
                                                            end
                                                        end
                                                    })
                                                end),
                                                AoEColor = scope:Computed(function(use, scope: typeof(scope))
                                                    local isSelected = scope:IsEqual(selectedSlotType, "AOEColor")
                                                    local hasIndicator = scope:IsValid(unitStates.AoEColor)

                                                    return scope:Slot({
                                                        Size = UDim2.fromOffset(56, 56),
                                                        Asset = unitStates.AoEColor,
                                                        Header = "",
                                                        Selected = isSelected,
                                                        Outlined = isSelected,
                                                        AssetType = "Item",
                                                        SubType = "AOEColor",
                                                        DisplayType = "Textless",
                                                        LayoutOrder = 10,

                                                        [Keys.TooltipPosition] = scope:Switch(hasIndicator)({
                                                            [false] = Vector2.new(0.5, 0)
                                                        }),
                                                        [Keys.Tooltip] = scope:Switch(hasIndicator)({
                                                            [false] = "AoE Color Slot"
                                                        }),

                                                        [OnEvent("Activated")] = function()
                                                            onSlotActivated("AOEColor", 1, peek(unitStates.AoEColor))
                                                        end,
                                                        [OnEvent("MouseButton2Click")] = function()
                                                            local aoEColor = peek(unitStates.AoEColor)
                                                            if aoEColor then
                                                                onUnequipAsset("Item", aoEColor, peek(unitStates.ID))
                                                            end
                                                        end
                                                    })
                                                end),
                                                Accessory = scope:Computed(function(use, scope: typeof(scope))
                                                    local isSelected = scope:IsEqual(selectedSlotType, "Accessory")
                                                    local hasAccessory = scope:IsValid(unitStates.Accessory)

                                                    return scope:Slot({
                                                        Size = UDim2.fromOffset(56, 56),
                                                        Asset = unitStates.Accessory,
                                                        Selected = isSelected,
                                                        Outlined = isSelected,
                                                        AssetType = "Accessory",
                                                        DisplayType = "Textless",
                                                        LayoutOrder = 10,

                                                        [Keys.TooltipPosition] = scope:Switch(hasAccessory)({
                                                            [false] = Vector2.new(0.5, 0)
                                                        }),
                                                        [Keys.Tooltip] = scope:Switch(hasAccessory)({
                                                            [false] = "Accessory Slot"
                                                        }),

                                                        [OnEvent("Activated")] = function()
                                                            onSlotActivated(
                                                                "Accessory",
                                                                1,
                                                                peek(unitStates.EquippedAccessoryID)
                                                            )
                                                        end,
                                                        [OnEvent("MouseButton2Click")] = function()
                                                            local accessoryId = peek(unitStates.EquippedAccessoryID)
                                                            if accessoryId then
                                                                onUnequipAsset("Accessory", accessoryId)
                                                            end
                                                        end
                                                    })
                                                end)
                                            }
                                        })
                                    }
                                end)
                            }
                        }),
                        Stats = scope:StatsWindow(Utils.merge(props, {
                            Size = scope:Switch(isStatsExpanded)({
                                [false] = UDim2.fromScale(1, 0),
                                [true] = scope:Switch(props.DisplaySlotsWhenExpanded)({
                                    Default = UDim2.new(1, 0, 0, 280),
                                    [true] = UDim2.fromScale(1, 0)
                                })
                            }),
                            AutomaticSize = scope:Switch(isStatsExpanded)({
                                [false] = Enum.AutomaticSize.Y,
                                [true] = Enum.AutomaticSize.None
                            }),
                            IsExpanded = isStatsExpanded,
                            LayoutOrder = 90,
                            ZIndex = 10,

                            Styling = {},
                            Overlay = {},

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = scope:Switch(scope:And(isStatsExpanded, props.DisplaySlotsWhenExpanded))({
                                        Default = Enum.UIFlexMode.None,
                                        [true] = Enum.UIFlexMode.Fill
                                    })
                                }
                            }
                        }))
                    }
                end
            end)
        },
        Styling = {
            props.Styling,

            Model = scope:ModelDisplay({
                Size = UDim2.fromScale(1.5, 1),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0),
                Model = unitStates.Model,
                Accessory = unitStates.Accessory,
                CameraDistance = props.CameraDistance or 12,
                -- CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                -- local inputPosition = use(inputPosition) or Vector2.zero return
                -- inputPosition.X * -0.75 end),
                CameraOffset = cameraOffset, --scope:Lerp(initialCameraOffset, cameraOffset, intro),
                ModelOffset = unitStates.ViewportOffset,
                ImageTransparency = 0, -- scope:Lerp(1, props.ImageTransparency or 0, intro),
                ShadowTransparency = 0 -- scope:Lerp(1, 0, intro),
            })
        },

        [Children] = scope:New "UIFlexItem" {
            FlexMode = Enum.UIFlexMode.Fill
        }
    })))
end
