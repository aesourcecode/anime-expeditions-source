local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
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
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleBackground = require(Package.Components.Effects.SparkleBackground),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Checkered = require(Package.Components.Patterns.Checkered),
    AccessoryProcessor = require(Package.Components.Processors.Asset.Accessory),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    ActionPrompt = require(Package.Components.Prompts.Actions)
}

export type Properties = StyledBlock.Properties & {
    ID: Fusion.UsedAs<string>?,
    EquippingUnitID: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideActions: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local accessoryStates = scope:AccessoryProcessor({
        ID = props.ID
    })
    local requiredUnitStates = scope:UnitProcessor({
        Asset = accessoryStates.RequiredUnit
    })
    local hasDescription = scope:IsValid(accessoryStates.Description)

    -- Styling
    local intro = scope:Intro(8)
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = scope:Switch(accessoryStates.HasAsset)({
        [false] = props.Gradient,
        [true] = accessoryStates.Gradient
    })

    scope:Observer(accessoryStates.Asset):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions

    return component:set(scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PreviewWindow({
                SubHeaderText = scope:Switch(accessoryStates.HasAsset)({
                    [true] = scope:Output(
                        string.format,
                        "%s %s Accessory",
                        accessoryStates.Rarity,
                        accessoryStates.SubType
                    )
                }),
                HeaderText = accessoryStates.Name,
                Gradient = gradient,
                ZIndex = -10,

                Styling = {
                    props.Styling,

                    Model = scope:ModelDisplay({
                        Size = UDim2.fromScale(1.5, 1),
                        Position = UDim2.fromScale(0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0),
                        Model = accessoryStates.Model,
                        CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return inputPosition.X * -0.75
                        end),
                        RotationOffset = 0,
                        CameraOffset = accessoryStates.CameraOffset,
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
                if not use(hasDescription) then
                    return
                end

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
                            Text = accessoryStates.Description,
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
            end),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if not use(accessoryStates.Equipped) then
                    return
                end

                local unitStates = scope:UnitProcessor({
                    ID = accessoryStates.EquippedID
                })

                return scope:DarkGrayLabel({
                    Label = "Equipped Unit",
                    Text = scope:Output(
                        Utils.transparency,
                        scope:Output(Utils.weight, unitStates.Name, "ExtraBold"),
                        0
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
            end),
            RequiredUnit = scope:Computed(function(use, scope: typeof(scope))
                if not use(accessoryStates.IsUnitRequired) then
                    return
                end

                return scope:DarkGrayLabel({
                    Label = "Required Unit",
                    Text = requiredUnitStates.Name,
                    LayoutOrder = 80
                })
            end),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HideActions) then
                    return
                end

                return scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 100,

                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 30,

                        [Children] = {
                            PlayerEquip = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.EquippingUnitID) then
                                    return
                                end

                                local isEquipped = scope:TKeyOf(accessoryStates.Data, { "PlayerEquipped" })

                                -- Functions
                                local function onEquip()
                                    local assetId = peek(accessoryStates.ID)
                                    if peek(isEquipped) then
                                        Actions.FireNode("ACCESSORY_UNEQUIP_PLAYER", "FireServer", assetId)
                                    else
                                        Actions.FireNode("ACCESSORY_EQUIP_PLAYER", "FireServer", assetId)
                                    end
                                end

                                return scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 56),
                                    AssetStates = accessoryStates,
                                    Gradient = scope:Switch(isEquipped)({
                                        Default = Colors.Gradients.Green,
                                        [true] = Colors.Gradients.Red
                                    }),
                                    Text = scope:Switch(isEquipped)({
                                        Default = "Equip to Player",
                                        [true] = "Unequip from Player"
                                    }),
                                    TextSize = 22,
                                    Visible = accessoryStates.HasAsset,

                                    [OnEvent("Activated")] = onEquip
                                })
                            end),
                            Equip = scope:EquipButton({
                                Size = UDim2.new(1, 0, 0, 56),
                                AssetStates = accessoryStates,
                                EquippingUnitID = props.EquippingUnitID,
                                EquippingSlotIndex = props.EquippingSlotIndex,
                                Gradient = gradient,
                                LayoutOrder = 10,

                                OnEquip = Actions.EquipAccessory,
                                OnUnequip = Actions.UnequipAccessoryFromAccessoryId
                            })
                        }
                    }),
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
    })))
end
