local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Portals = Dependencies.Information.Portals

local PortalProcessor = require(Package.Components.Processors.Asset.Portal)
local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    KeywordTooltip = require(Package.Components.Tooltips.Base.Keyword)
}

export type Properties = StyledIconLabel.Properties & PortalProcessor.Properties & {
    PortalStates: PortalProcessor.State
}

local DefaultProperties: Properties = {
    Theme = "FutureGray",
    StyledBlockConstructor = Components.ThemedBlock,
    Gradient = Colors.Gradients.TraitReroll
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local portalStates: PortalProcessor.State = props.PortalStates or scope:PortalProcessor(props)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(portalStates.IsAugmentable) then
            return
        end

        -- States
        local augments = scope:TKeyOf(portalStates.Data, { "Augment" }, 0)
        local maxAugments = Portals.MaxAugments

        -- Styling
        local gradient = props.Gradient
        local brightGradient = Utils.overlay(gradient)

        return scope:StyledIconLabel(Utils.merge(props, {
            Icon = Images.Icons_26px.PortalAugment,
            Gradient = brightGradient,
            PaddingRight = UDim.new(0, 8),

            Content = scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, -6),
                LayoutOrder = 100,

                [Children] = scope:ForPairs(
                    table.create(maxAugments, true),
                    function(use, scope: typeof(scope), index: number)
                        local isEmpty = scope:IsLessThan(augments, index)

                        return index,
                            scope:Icon_26px({
                                Icon = scope:Switch(isEmpty)({
                                    Default = Images.Icons_26px.PortalAugmentStar,
                                    [true] = Images.Icons_26px.EmptyPortalAugmentStar
                                }),
                                ImageGradient = scope:Switch(isEmpty)({
                                    [true] = Colors.Gradients.DarkGrey,
                                    [false] = gradient
                                }),
                                ImageTransparency = props.ImageTransparency,
                                LayoutOrder = index
                            })
                    end
                )
            }),

            [Keys.Tooltip] = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                return scope:KeywordTooltip({
                    Keyword = "PortalAugment",

                    PreviewContent = {
                        scope:Icon_26px({
                            Size = UDim2.fromOffset(26 * 3, 26 * 3),
                            Icon = Images.Icons_26px.PortalAugment,
                            ImageGradient = brightGradient
                        })
                    }
                })
            end
        }))
    end)
end
