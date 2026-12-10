local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    EquipmentAccent = require(Package.Components.Effects.EquipmentAccent),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Sizeless = require(Package.Components.Base.Sizeless),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    EquipButton = require(Package.Components.Base.AssetPreview.EquipButton),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleBackground = require(Package.Components.Effects.SparkleBackground),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Checkered = require(Package.Components.Patterns.Checkered),
    CanScroll = require(Package.Components.Processors.CanScroll),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    EquipmentStats = require(Package.Components.Prompts.UnitEquipment.EquipmentStats),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

export type Properties = StyledBlock.Properties & EquipmentProcessor.Properties & {
    EquipmentStates: EquipmentProcessor.State?,
    ID: Fusion.Value<string>?,
    EquippingUnitID: Fusion.UsedAs<string>?,
    EquippingSlotIndex: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideDescription: Fusion.UsedAs<boolean>?,
    HideActions: Fusion.UsedAs<boolean>?,
    OnSelectUnit: ((unitId: string) -> ())?,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8),
    Gradient = Colors.Gradients.Rare,
    DisplayQuality = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local equipmentStates: EquipmentProcessor.State = props.EquipmentStates or scope:EquipmentProcessor(props)
    local requiredUnitStates = scope:UnitProcessor({
        Asset = equipmentStates.RequiredUnit
    })
    local hasDescription = scope:IsValid(equipmentStates.Description)
    local hasStatContent = scope:Or(equipmentStates.HasStats, equipmentStates.HasPassives, equipmentStates.HasAbilities)

    -- Styling
    local intro = scope:Intro(8)

    local gradient = scope:Switch(equipmentStates.HasAsset)({
        [false] = props.Gradient,
        [true] = equipmentStates.Gradient
    })
    scope:Observer(equipmentStates.Asset):onChange(function()
        intro:setPosition(0)
    end)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PreviewWindow({
                Size = UDim2.new(1, 0, 0, 160),
                SubHeaderText = scope:Switch(equipmentStates.HasAsset)({
                    [true] = equipmentStates.PresentationLabel
                }),
                HeaderText = equipmentStates.Name,
                Gradient = gradient,
                ZIndex = -10,

                Styling = {
                    props.Styling,
                    ExaltedAccent = scope:EquipmentAccent({
                        Gradient = equipmentStates.AccentGradient,
                        CornerRadius = props.CornerRadius
                    }),

                    Icon = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,

                        [Children] = {
                            scope:AssetIcon({
                                Size = UDim2.new(1, -24, 1, -24),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                AssetStates = equipmentStates,
                                ImageTransparency = scope:Lerp(1, props.ImageTransparency or 0, intro),
                                ZIndex = 10,

                                [Children] = scope:New "UISizeConstraint" {
                                    MaxSize = Vector2.new(160, 160)
                                }
                            }),
                            scope:ModelDisplay({
                                Size = UDim2.fromScale(1, 1),
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0),
                                Model = requiredUnitStates.Model,
                                CameraDistance = 4.5,
                                CameraRotation = 0.5,
                                CameraOffset = Vector3.new(-1.5, 1.35, 0),
                                ImageTransparency = 0.85,
                                ShadowTransparency = 0
                            })
                        }
                    }
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Stats = scope:DarkGrayScrollingFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        LayoutOrder = 20,

                        Content = {
                            scope:EquipmentStats({
                                EquipmentStates = equipmentStates,
                                Padding = UDim.new(0, 6)
                            }),
                            Empty = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasStatContent) then
                                    return scope:DarkGrayLabel({
                                        Label = "No Stats",
                                        TextXAlignment = Enum.TextXAlignment.Center
                                    })
                                end
                            end)
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.HideDescription) and use(hasDescription) then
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
                                        Text = equipmentStates.Description,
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
                    Equipped = scope:Computed(function(use, scope: typeof(scope))
                        if use(equipmentStates.Equipped) then
                            local unitStates = scope:UnitProcessor({
                                ID = equipmentStates.EquippedID
                            })

                            return scope:DarkGrayLabel({
                                Label = "Equipped Unit",
                                Text = scope:Output(Utils.weight, unitStates.Name, "ExtraBold"),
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
                    RequiredUnit = scope:Computed(function(use, scope: typeof(scope))
                        if use(equipmentStates.IsUnitRequired) then
                            return scope:DarkGrayLabel({
                                Label = "Required Unit",
                                Text = requiredUnitStates.Name,
                                LayoutOrder = -90
                            })
                        end
                    end)
                }
            }),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HideActions) then
                    return
                end

                local navigationButton = scope:Value()

                return scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 100,

                    Content = {
                        Navigation = scope:Computed(function(use, scope: typeof(scope))
                            if use(Shared.UINavigation) ~= "EquipEquipment" then
                                return
                            end
                            if not use(equipmentStates.HasAsset) then
                                return
                            end

                            scope:HighlightInput({
                                GuiObjects = { navigationButton }
                            })
                        end),
                        Equip = navigationButton:set(scope:EquipButton({
                            Size = UDim2.fromOffset(0, 56),
                            AssetStates = equipmentStates,
                            EquippingUnitID = props.EquippingUnitID,
                            EquippingSlotIndex = props.EquippingSlotIndex,
                            Gradient = gradient,
                            LayoutOrder = 10,

                            OnEquip = Actions.EquipEquipment,
                            OnUnequip = Actions.UnequipEquipment,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }))
                    },
                    Styling = scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(1, 1)
                    })
                })
            end)
        }
    }))
end
