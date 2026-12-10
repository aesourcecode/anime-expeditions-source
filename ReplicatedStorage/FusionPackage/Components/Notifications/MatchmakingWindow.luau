local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    PlayerIcon = require(Package.Components.Icons.Player),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner)
}

type Properties = DarkGrayBlock.Properties & {
    InitialPosition: Fusion.UsedAs<UDim2>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(640, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.fromScale(0.5, 0),
    InitialPosition = UDim2.fromScale(0.5, 0.05),
    AnchorPoint = Vector2.new(0.5, 0),
    CornerRadius = Constants.CornerRadius.Prompt
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local serverTime = scope:ServerTime()
    local startTime = peek(serverTime)
    local isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")

    local localQueueData = scope:GetState("LocalPartyQueueData")
    local mapStates = scope:QueueDataProcessor(localQueueData)

    -- Styling
    local intro = scope:Intro(12)

    return scope:DarkGrayBlock(Utils.merge(props, {
        StrokeTransparency = 0,
        Position = scope:Lerp(props.InitialPosition, props.Position, intro),
        Content = {
            props.Content,

            Header = scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 36),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(22, 22),
                        Icon = scope:Switch(isMatchmakingFound)({
                            Default = Images.Icons_26px.Search,
                            [true] = Images.Icons_26px.Check
                        }),
                        ImageTransparency = 0.25
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Switch(isMatchmakingFound)({
                            Default = "Matchmaking...",
                            [true] = "Match Found!"
                        }),
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local serverTime = use(serverTime) or 0
                            local timeElapsed = serverTime - startTime
                            return Utils.formatTimeHMS(timeElapsed)
                        end),
                        TextSize = 20,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                },
                Styling = scope:RoundFrame({
                    BackgroundColor3 = Colors.Black,
                    CornerRadius = props.CornerRadius,
                    CornerPosition = Vector2.new(0.5, 0)
                })
            }),
            scope:Block({
                Size = UDim2.new(1, 0, 0, 136),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:GamemodeBanner({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        MapStates = mapStates,
                        DisableIntro = true,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Cancel = scope:PrimaryButton({
                        Size = UDim2.new(0, 64, 1, 0),
                        Icon = scope:Switch(isMatchmakingFound)({
                            Default = Images.Icons_26px.Cancel,
                            [true] = Images.Icons_26px.Check
                        }),
                        Gradient = Colors.Gradients.Red,
                        Disabled = isMatchmakingFound,
                        LayoutOrder = 10,

                        [Keys.Tooltip] = "Cancel Matchmaking",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                        [OnEvent("Activated")] = function()
                            Actions.CancelMatchmaking()
                        end
                    })
                }
            })
        },
        [Children] = scope:New "UIScale" {
            Scale = scope:DeviceScale()
        }
    }))
end
