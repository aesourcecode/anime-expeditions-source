local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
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
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    PlayerIcon = require(Package.Components.Icons.Player),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner)
}

type Properties = DarkGrayBlock.Properties & {
    PartyId: Fusion.UsedAs<string>?,
    OnJoin: (leader: Player) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 200),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local partyId = props.PartyId
    local partyData = scope:KeyOf(Dependencies.PublicParties, partyId)
    local partyStates = scope:PartyDataProcessor({
        PartyData = partyData
    })
    local mapStates = scope:QueueDataProcessor(partyStates.QueueData)

    return scope:DarkGrayBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8)
            },
            scope:GamemodeBanner({
                Size = UDim2.new(1, 0, 0, 120),
                AutomaticSize = Enum.AutomaticSize.None,
                MapStates = mapStates,
                DisableIntro = true
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:ForPairs(
                                scope:Output(table.create, partyStates.MaxPlayers, true),
                                function(use, scope: typeof(scope), index: number)
                                    local player = scope:KeyOf(partyStates.Players, index)
                                    local hasPlayer = scope:IsValid(player, "Instance")

                                    return index,
                                        scope:PlayerIcon({
                                            Size = UDim2.fromScale(1, 1),
                                            Player = player,
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 0.5,

                                            [Keys.Tooltip] = scope:PropertyOf(player, "Name"),

                                            [Children] = {
                                                scope:New "UIAspectRatioConstraint" {},
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                },
                                                scope:Stroke({
                                                    Thickness = 2,
                                                    Inset = 2,
                                                    Color = scope:Switch(hasPlayer)({
                                                        [true] = Colors.Gray,
                                                        [false] = Colors.DarkGray
                                                    }),
                                                    CornerRadius = UDim.new(0, 6)
                                                })
                                            }
                                        })
                                end
                            )
                        }
                    }),
                    Join = scope:PrimaryButton({
                        Size = UDim2.new(0, 240, 1, 0),
                        Text = "Join Party",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            props.OnJoin(peek(partyStates.Leader))
                        end
                    })
                }
            })
        }
    }))
end
