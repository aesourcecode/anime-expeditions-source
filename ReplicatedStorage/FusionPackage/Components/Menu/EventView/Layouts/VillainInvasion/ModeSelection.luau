local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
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
    ModeButton = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.ModeButton)
}

type Properties = StyledBlock.Properties & {
    EventStates: EventProcessor.State,
    OnSelection: (mode: string) -> ()
}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(8)
    local clipped = scope:Value({})
    local unclipped = scope:Value({})
    local rotation = scope:Lerp(-15, 3, intro)
    local size = scope:Lerp(UDim2.fromScale(1.25, 1.25), UDim2.fromScale(1, 1), intro)

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        [Children] = {
            -- scope:ForPairs({"Event", "Crow"}, function(use, scope: typeof(scope),
            -- index: number, mode: string)

            scope:ForPairs({ "Infinite", "Crow" }, function(use, scope: typeof(scope), index: number, mode: string)
                local button = scope:ModeButton({
                    Size = UDim2.fromScale(0.5, 1),
                    Position = UDim2.fromScale((index - 1) * 0.5, 0),
                    Mode = mode,
                    EventStates = eventStates,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                    [OnEvent("Activated")] = function()
                        props.OnSelection(mode)
                    end
                })
                local buttonStates = scope:ButtonStates(button)

                scope:Observer(buttonStates.Hovering):onBind(function()
                    local isHovering = peek(buttonStates.Hovering)
                    local unclippedList = peek(unclipped)
                    local clippedList = peek(clipped)

                    if isHovering then
                        unclippedList[index] = button
                        clippedList[index] = nil
                        clipped:set(clippedList)
                        unclipped:set(unclippedList)
                    elseif not isHovering then
                        clippedList[index] = button
                        unclippedList[index] = nil
                        unclipped:set(unclippedList)
                        clipped:set(clippedList)
                    end
                end)

                return index
            end),
            scope:New "CanvasGroup" {
                Size = size,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Rotation = rotation,
                        BackgroundTransparency = 1,

                        [Children] = {
                            clipped
                        }
                    }
                }
            },
            scope:New "Frame" {
                Size = size,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = rotation,
                BackgroundTransparency = 1,

                [Children] = {
                    unclipped
                }
            },
            scope:New "Frame" {
                Size = size,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = rotation,
                BackgroundTransparency = 1,
                ZIndex = -10,

                [Children] = {
                    scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(1, 64, 1, 64), UDim2.new(1, 12, 1, 12), intro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black
                    }
                }
            }
        }
    }
end
