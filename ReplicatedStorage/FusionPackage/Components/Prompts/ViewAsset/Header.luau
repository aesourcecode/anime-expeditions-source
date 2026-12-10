local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local isEquipment = scope:IsEqual(assetStates.Type, "Equipment")
    local isPortal = scope:IsEqual(assetStates.Type, "Portal")

    -- Styling
    local intro = props.Intro or scope:Intro(12)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, 32), UDim.new(), intro),
                PaddingBottom = UDim.new(0, 32)
            },
            Default = scope:Computed(function(use, scope: typeof(scope))
                if not use(isEquipment) and not use(isPortal) then
                    return {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = assetStates.Name,
                            TextSize = 48,
                            TextXAlignment = Enum.TextXAlignment.Center
                        }),
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Output(string.format, "%s %s", assetStates.Rarity, assetStates.DisplayType),
                            TextSize = 32,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = assetStates.Gradient,
                                Keypoints = 3
                            }),
                            GradientRotation = 0,
                            StrokeThickness = 3.5,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        })
                    }
                end
            end),
            Equipment = scope:Computed(function(use, scope: typeof(scope))
                if use(isEquipment) then
                    local equipmentStates = scope:EquipmentProcessor(assetStates)

                    return {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = equipmentStates.Name,
                            TextSize = 48,
                            TextXAlignment = Enum.TextXAlignment.Center
                        }),
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Output(
                                string.format,
                                "%s %s",
                                equipmentStates.EquipmentType,
                                equipmentStates.DisplayType
                            ),
                            TextSize = 32,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = equipmentStates.Gradient,
                                Keypoints = 3
                            }),
                            GradientRotation = 0,
                            StrokeThickness = 3.5,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        })
                    }
                end
            end),
            Portal = scope:Computed(function(use, scope: typeof(scope))
                if use(isPortal) then
                    local portalStates = scope:PortalProcessor(assetStates)

                    return {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = portalStates.Name,
                            TextSize = 48,
                            TextXAlignment = Enum.TextXAlignment.Center
                        }),
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use)
                                local rarity = use(portalStates.Rarity)
                                if rarity == "Secret" then
                                    return `{rarity} Portal`
                                end
                                local portalTier = use(portalStates.Tier) or 1
                                return `Tier {portalTier} Portal`
                            end),
                            TextSize = 32,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = portalStates.Gradient,
                                Keypoints = 3
                            }),
                            GradientRotation = 0,
                            StrokeThickness = 3.5,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        })
                    }
                end
            end)
        }
    }))
end
