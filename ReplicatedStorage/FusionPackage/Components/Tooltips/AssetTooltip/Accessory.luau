local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AccessoryProcessor = require(Package.Components.Processors.Asset.Accessory)
local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ModelPreview = require(Package.Components.Tooltips.Styling.ModelPreview),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AccessoryProcessor = require(Package.Components.Processors.Asset.Accessory)
}

type Properties = BaseTooltip.Properties & {
    AccessoryStates: AccessoryProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local accessoryStates: AccessoryProcessor.State = props.AccessoryStates or scope:AccessoryProcessor(props)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = accessoryStates.Name,
        Subtitle = scope:Output(string.format, "%s %s Accessory", accessoryStates.Rarity, accessoryStates.SubType),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = accessoryStates.Gradient
        }),
        Description = accessoryStates.Description,
        Gradient = accessoryStates.Gradient,

        Content = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.HidePreview) then
                return {
                    scope:ModelPreview({
                        Model = accessoryStates.Model,
                        CameraOffset = accessoryStates.CameraOffset,
                        RotationOffset = 0,
                        Gradient = accessoryStates.Gradient,
                        LayoutOrder = 20
                    })
                }
            end
        end),
        FooterContent = scope:Computed(function(use, scope: typeof(scope))
            if use(accessoryStates.IsUnitRequired) or use(accessoryStates.Equipped) then
                local requiredUnit = accessoryStates.RequiredUnit
                local unitStates = scope:UnitProcessor({
                    ID = accessoryStates.EquippedID,
                    Asset = requiredUnit
                })

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local prefix = if use(accessoryStates.Equipped) then "Equipped" else "Equippable"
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
                            if use(accessoryStates.Equipped) then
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
