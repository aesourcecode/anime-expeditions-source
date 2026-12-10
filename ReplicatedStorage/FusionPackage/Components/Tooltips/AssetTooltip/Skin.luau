local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local SkinProcessor = require(Package.Components.Processors.Asset.Skin)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ModelPreview = require(Package.Components.Tooltips.Styling.ModelPreview),
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    SkinProcessor = require(Package.Components.Processors.Asset.Skin)
}

type Properties = BaseTooltip.Properties & {
    SkinStates: SkinProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local skinStates: SkinProcessor.State = props.SkinStates or scope:SkinProcessor(props)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = skinStates.Name,
        Subtitle = scope:Output(string.format, "%s Skin", skinStates.Rarity),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = skinStates.Gradient
        }),
        Description = skinStates.Description,
        Gradient = skinStates.Gradient,

        Content = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.HidePreview) then
                return {
                    scope:ModelPreview({
                        Model = skinStates.Model,
                        ModelOffset = skinStates.ViewportOffset,
                        CameraDistance = 8.5,
                        Gradient = skinStates.Gradient,
                        LayoutOrder = 20
                    })
                }
            end
        end),
        FooterContent = scope:Computed(function(use, scope: typeof(scope))
            local requiredUnits = Dependencies.Information:GetAllowedUnits(use(skinStates.RequiredUnit))
            local equipped = use(skinStates.Equipped)
            local unitStates = scope:UnitProcessor({
                ID = skinStates.EquippedID,
                Asset = if equipped then nil else requiredUnits[1]
            })
            local allowedNames = {}
            for _, unitName in requiredUnits do
                table.insert(allowedNames, Dependencies.Information:GetAssetDisplayName(unitName))
            end
            local allowedLabel = if #allowedNames > 0 then table.concat(allowedNames, ", ") else "Any Unit"

            return scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                Visible = scope:Computed(function(use)
                    return use(skinStates.Equipped)
                        or use(unitStates.HasUnit)
                        or #requiredUnits > 0
                        or not use(skinStates.IsUnitRequired)
                end),
                LayoutOrder = 10,

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local prefix = if use(skinStates.Equipped) then "Equipped" else "Equippable"
                            local unitName = if use(skinStates.Equipped) then use(unitStates.Name) else allowedLabel
                            return `{prefix} on {Utils.transparency(Utils.weight(unitName, "ExtraBold"), 0)}`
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
                        if use(skinStates.Equipped) then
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
        end)
    }))
end
