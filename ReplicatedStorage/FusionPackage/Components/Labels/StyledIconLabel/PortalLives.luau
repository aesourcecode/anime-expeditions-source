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

local PortalProcessor = require(Package.Components.Processors.Asset.Portal)
local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

export type Properties = StyledIconLabel.Properties & PortalProcessor.Properties & {
    PortalStates: PortalProcessor.State
}

local DefaultProperties: Properties = {
    Theme = "FutureGray",
    StyledBlockConstructor = Components.ThemedBlock,
    Gradient = Colors.Gradients.BrightRed
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local portalStates: PortalProcessor.State = props.PortalStates or scope:PortalProcessor(props)
    local losses = scope:TKeyOf(portalStates.Data, { "Losses" }, 0)
    local lives = Dependencies.Information.Portals.Lives

    -- Styling
    local gradient = props.Gradient
    local brightGradient = Utils.overlay(gradient)

    return scope:StyledIconLabel(Utils.merge(props, {
        Icon = Images.Icons_26px.PortalLives,
        Gradient = brightGradient,
        PaddingRight = UDim.new(0, 8),

        Content = scope:Block({
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, -6),
            LayoutOrder = 100,

            [Children] = scope:ForPairs(table.create(lives, true), function(use, scope: typeof(scope), index: number)
                local isEmpty = scope:IsGreaterThan(losses, index - 1)

                return index,
                    scope:Icon_26px({
                        Icon = scope:Switch(isEmpty)({
                            [true] = Images.Icons_26px.EmptyPortalLife,
                            [false] = Images.Icons_26px.PortalLife
                        }),
                        ImageGradient = scope:Switch(isEmpty)({
                            [true] = Colors.Gradients.DarkGrey,
                            [false] = brightGradient
                        }),
                        ImageTransparency = props.ImageTransparency,
                        LayoutOrder = -index
                    })
            end)
        }),

        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:BaseTooltip({
                Title = "Portal Attempts",
                Subtitle = "Portal Mechanic",
                SubtitleGradient = brightGradient,
                SubtitleGradientRotation = 90,
                Description = scope:Computed(function(use)
                    local losses = use(losses)
                    local livesLeft = lives - losses
                    local formattedLives = Utils.transparency(livesLeft, 0)
                    local suffix = if livesLeft == 1 then "" else "s"
                    return `This portal has {formattedLives} more attempt{suffix} before it disappears!`
                end),
                Gradient = brightGradient,

                PreviewContent = {
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(26 * 3, 26 * 3),
                        Icon = Images.Icons_26px.PortalLives,
                        ImageGradient = brightGradient
                    })
                }
            })
        end
    }))
end
