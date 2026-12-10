local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local Components = {
    EquipmentAccent = require(Package.Components.Effects.EquipmentAccent),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    EquipmentStats = require(Package.Components.Prompts.UnitEquipment.EquipmentStats)
}

type Properties = BaseTooltip.Properties & {
    EquipmentStates: EquipmentProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local equipmentStates = props.EquipmentStates or scope:EquipmentProcessor(props)

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Size = props.Size
            or scope:Computed(function(use, scope: typeof(scope))
                if use(equipmentStates.HasPassives) or use(equipmentStates.HasAbilities) then
                    return UDim2.fromOffset(560, 0)
                end
                return UDim2.fromOffset(400, 0)
            end),
        Title = equipmentStates.Name,
        Subtitle = equipmentStates.PresentationLabel,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = equipmentStates.Gradient
        }),
        Description = equipmentStates.Description,
        Overlay = {
            props.Overlay,
            scope:EquipmentAccent({ Gradient = equipmentStates.AccentGradient, CornerRadius = UDim.new(0, 8) })
        },
        Gradient = equipmentStates.Gradient,

        Content = {
            props.Content,
            scope:EquipmentStats({
                EquipmentStates = equipmentStates,
                LayoutOrder = 20
            })
        },
        PreviewContent = scope:Computed(function(use, scope: typeof(scope))
            if use(props.HidePreview) then
                return
            end

            return scope:AssetIcon({
                Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
                AssetStates = equipmentStates,
                ImageTransparency = scope:Lerp(1, 0, intro),
                Shining = true,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(0.4, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    }),
                    Rotation = 90
                }
            })
        end),
        FooterContent = scope:Computed(function(use, scope: typeof(scope))
            if use(equipmentStates.IsUnitRequired) or use(equipmentStates.Equipped) then
                local requiredUnit = equipmentStates.RequiredUnit
                local unitStates = scope:UnitProcessor({
                    ID = equipmentStates.EquippedID,
                    Asset = requiredUnit
                })

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    Visible = unitStates.HasUnit,
                    LayoutOrder = 10,

                    [Children] = {
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local prefix = if use(equipmentStates.Equipped) then "Equipped" else "Equippable"
                                return `{prefix} on {Utils.transparency(
                                    Utils.weight(use(unitStates.Name), "ExtraBold"),
                                    0
                                )}`
                            end),
                            TextSize = 17,
                            TextTransparency = 0.25,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                            TextWrapped = true,
                            LayoutOrder = 100,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        Equipped = scope:Computed(function(use, scope: typeof(scope))
                            if use(equipmentStates.Equipped) then
                                return scope:New "Frame" {
                                    Size = UDim2.fromOffset(16, 16),
                                    BackgroundTransparency = 1,

                                    [Children] = scope:Sizeless({
                                        [Children] = scope:Icon_26px({
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Icon = Images.Icons_26px.Check,
                                            LayoutOrder = 10,

                                            [Children] = scope:New "UIGradient" {
                                                Color = Colors.Gradients.Green,
                                                Rotation = 90
                                            }
                                        })
                                    })
                                }
                            end
                        end)
                    }
                })
            end
        end)
    }))
end
