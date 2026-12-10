local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Offset = require(Package.Components.Base.Offset),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BannerModel = require(Package.Components.Base.ModelDisplay.Banner),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    GamemodeButton = require(Package.Components.Menu.PartyView.GamemodeBanner.Button)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 280,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local layoutItem = scope:KeyOf(props.Layout, index)
            local queueData = scope:KeyOf(layoutItem, "QueueData")
            local rewardAsset = scope:KeyOf(layoutItem, "Reward")
            local mapStates = scope:QueueDataProcessor(queueData)

            -- Styling
            local intro = scope:Intro(8)

            -- Styling
            local intro = scope:Intro(12)
            local alignment = scope:KeyOf(layoutItem, "Alignment")
            local offsetPosition = scope:Switch(alignment)({
                Default = UDim2.fromOffset(-120, 0),
                Right = UDim2.fromOffset(120, 0)
            })

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 280),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 48),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 32),
                        PaddingRight = UDim.new(0, 32)
                    },
                    ModelPreview = scope:New "Frame" {
                        Size = UDim2.fromScale(0.3, 1),
                        BackgroundTransparency = 1,
                        LayoutOrder = scope:Switch(alignment)({
                            Default = -10,
                            Right = 10
                        }),

                        [Children] = {
                            scope:BannerModel({
                                Size = UDim2.fromScale(1.25, 1.25),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                CameraDistance = 8.5,
                                CameraRotation = scope:Switch(alignment)({
                                    Default = -0.25,
                                    Right = 0.5
                                }),
                                CameraOffset = Vector3.new(0, 0.25, 0),
                                Name = rewardAsset,
                                SubLabel = scope:Output(string.format, "[%s Reward]", mapStates.GamemodeDisplayName),
                                Gradient = mapStates.GamemodeGradient,
                                LabelPosition = UDim2.fromScale(0.5, 0.75),
                                TextSize = 32,
                                GradientTransparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.2, 0),
                                    NumberSequenceKeypoint.new(0.6, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                IntroSpring = scope:Intro(12),

                                [Children] = {
                                    scope:DirectionalSpecks({
                                        Gradient = mapStates.GamemodeGradient,
                                        Direction = -Vector2.yAxis,
                                        Count = 16,
                                        ZIndex = 1000
                                    })
                                }
                            }),
                            scope:Shine({
                                Size = UDim2.fromScale(2.5, 2.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Gradient = mapStates.GamemodeGradient,
                                Transparency = 0,
                                GradientRotation = 90,
                                StaticGradient = true,
                                TransparencyGradient = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.8, 1),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                ZIndex = -50,

                                [Children] = {
                                    scope:New "UIAspectRatioConstraint" {}
                                }
                            })
                        }
                    },
                    scope:Offset({
                        Size = UDim2.fromOffset(0, 240),
                        OffsetPosition = scope:Lerp(offsetPosition, UDim2.new(), intro),
                        ZIndex = 10,

                        Content = scope:GamemodeButton({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            MapStates = mapStates,
                            DisableIntro = true,

                            [OnEvent("Activated")] = function()
                                local queueData = peek(queueData)
                                if queueData.Gamemode == "Event" and queueData.EventId then
                                    Actions.ViewEventGamemode(queueData.EventId)
                                else
                                    Actions.ViewGamemode(
                                        peek(mapStates.Gamemode),
                                        peek(mapStates.MapName),
                                        peek(mapStates.ActName)
                                    )
                                end
                            end
                        }),
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            })
        end
    }
end
