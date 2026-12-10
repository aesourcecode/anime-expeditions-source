local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    CrowDecal = require(Package.Components.Decals.CrowDecal),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ActButton = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.ActButton)
}

type Properties = StyledBlock.Properties & {
    EventStates: EventProcessor.State,
    OnSelection: (mode: string) -> ()
}
local DefaultProperties: Properties = {}
const DISPLAY_PARAMS = {
    { Height = 0.75, Rotation = -3 },
    { Height = 0.25, Rotation = 3 },
    { Height = 1, Rotation = -3 },
    { Height = 0.5, Rotation = 3 }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(8)
    local _rotation = scope:Lerp(-15, 3, intro)
    local _size = scope:Lerp(UDim2.fromScale(1.25, 1.25), UDim2.fromScale(1, 1), intro)
    local gradient = eventStates.ActiveGradient
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    return {
        Content = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,

            [Children] = {
                scope:StyledScrollingFrame({
                    Size = UDim2.fromScale(1, 1),
                    ScrollingDirection = Enum.ScrollingDirection.X,
                    ScrollBarImageColor3 = primaryColor,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 80),
                    PaddingLeft = UDim.new(0, 80),
                    PaddingRight = UDim.new(0, 80),
                    PaddingTop = UDim.new(0, 80),
                    PaddingBottom = UDim.new(0, 80),
                    ClipsDescendants = false,

                    Content = {
                        scope:ForPairs(
                            { "Act 1", "Act 2", "Act 3", "Crow" },
                            function(use, scope: typeof(scope), index: number, actName: string)
                                return index,
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(0, 1),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        BackgroundTransparency = 1,

                                        [Children] = {
                                            scope:ActButton({
                                                Position = UDim2.fromScale(0, DISPLAY_PARAMS[index].Height),
                                                AnchorPoint = Vector2.new(0, DISPLAY_PARAMS[index].Height),
                                                Rotation = DISPLAY_PARAMS[index].Rotation,
                                                ActName = actName,
                                                EventStates = eventStates,

                                                [OnEvent("Activated")] = function()
                                                    props.OnSelection(actName)
                                                end
                                            })
                                        }
                                    }
                            end
                        )
                    }
                })
            }
        }
    }
end
