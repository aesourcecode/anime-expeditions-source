local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ReleaseTournamentLayout = require(Package.Components.Menu.EventView.Layouts.ReleaseTournament)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    ReleaseTournamentLayout = require(Package.Components.Menu.EventView.Layouts.ReleaseTournament),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    SkinProcessor = require(Package.Components.Processors.Asset.Skin)
}

type Properties = ReleaseTournamentLayout.Properties

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)

    return scope:ReleaseTournamentLayout(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.25, 1, intro)
                    },
                    Models = scope:Computed(function(use, scope: typeof(scope))
                        local skinList = {
                            "GokuSS1BallinSkin",
                            "TrunksBallinSkin",
                            "VegetaBallinSkin",
                            "GohanBallinSkin",
                            "CellBallinSkin"
                        }
                        local colors = {
                            GokuSS1BallinSkin = Colors.Yellow,
                            TrunksBallinSkin = Colors.Blue,
                            VegetaBallinSkin = Colors.Purple,
                            GohanBallinSkin = Colors.White,
                            CellBallinSkin = Colors.Green
                        }
                        local skins = {}
                        for _, skinName in skinList do
                            table.insert(
                                skins,
                                scope:SkinProcessor({
                                    Asset = skinName
                                })
                            )
                        end

                        return scope:New "Frame" {
                            Size = UDim2.fromOffset(1600, 800),
                            Position = UDim2.fromScale(0.5, 0.65),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,

                            [Children] = {
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.2, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = skins[1].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    LightBrightness = 0,
                                    Scale = 0.8,
                                    Distance = scope:Lerp(6.5, 5.5, intro),
                                    OutlineColor = colors[skinList[1]],
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = skins[2].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    LightBrightness = 0,
                                    Scale = 0.7,
                                    Distance = scope:Lerp(5.5, 4.5, intro),
                                    OutlineColor = colors[skinList[2]],
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.8, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = skins[3].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    LightBrightness = 0,
                                    Scale = 0.8,
                                    Distance = scope:Lerp(6.5, 5.5, intro),
                                    OutlineColor = colors[skinList[3]],
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.35, 0.3),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = skins[4].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    LightBrightness = 0,
                                    Scale = 0.9,
                                    Distance = scope:Lerp(8.5, 7.5, intro),
                                    OutlineColor = colors[skinList[4]],
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.65, 0.3),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = skins[5].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    LightBrightness = 0,
                                    Scale = 0.9,
                                    Distance = scope:Lerp(8.5, 7.5, intro),
                                    OutlineColor = colors[skinList[5]],
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                })
                            }
                        }
                    end)
                }
            }
        }
    }))
end
