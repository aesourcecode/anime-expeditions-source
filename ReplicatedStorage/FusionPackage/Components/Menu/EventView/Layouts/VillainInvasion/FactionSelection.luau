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
local Frame = require(Package.Components.Base.Frame)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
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
    FactionButton = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.FactionButton)
}

type Properties = Frame.Properties & {
    SelectedFactions: Fusion.UsedAs<{ string }?>,
    EventStates: EventProcessor.State,

    OnSelection: (faction: string) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- States

    -- Styling
    local intro = scope:Intro(8)
    local clipped = scope:Value({})
    local unclipped = scope:Value({})
    local rotation = scope:Lerp(-15, 3, intro)
    local size = scope:Lerp(UDim2.fromScale(1.25, 1.25), UDim2.fromScale(1, 1), intro)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:ForPairs(
                { "Tartaros", "Sword", "Death", "Dawn" },
                function(use, scope: typeof(scope), index: number, faction: string)
                    local isSelected = scope:IsValid(scope:Output(table.find, props.SelectedFactions, faction))
                    local button = scope:FactionButton({
                        Position = UDim2.fromScale((index + 1) % 2 * 0.5, math.floor((index - 1) / 2) * 0.5),
                        Faction = faction,
                        Selected = isSelected,
                        EventStates = eventStates,

                        HorizontalAlignment = scope:Switch(index)({
                            [1] = Enum.HorizontalAlignment.Left,
                            [2] = Enum.HorizontalAlignment.Right,
                            [3] = Enum.HorizontalAlignment.Left,
                            [4] = Enum.HorizontalAlignment.Right
                        }),
                        VerticalAlignment = scope:Switch(index)({
                            [1] = Enum.VerticalAlignment.Top,
                            [2] = Enum.VerticalAlignment.Top,
                            [3] = Enum.VerticalAlignment.Bottom,
                            [4] = Enum.VerticalAlignment.Bottom
                        }),

                        [OnEvent("Activated")] = function()
                            props.OnSelection(faction)
                        end
                    })
                    local buttonStates = scope:ButtonStates(button)

                    scope:Observer(buttonStates.Hovering):onBind(function()
                        local _isHovering = peek(buttonStates.Hovering)
                        local unclippedList = peek(unclipped)
                        local clippedList = peek(clipped)

                        -- if isHovering then
                        unclippedList[index] = button
                        clippedList[index] = nil
                        clipped:set(clippedList)
                        unclipped:set(unclippedList)
                        -- elseif not isHovering then clippedList[index] = button
                        -- unclippedList[index] = nil unclipped:set(unclippedList)
                        -- clipped:set(clippedList) end
                    end)

                    return index
                end
            ),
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
    }))
end
