local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    DifficultyButton = require(Package.Components.Base.Button.Difficulty),
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    PlayerIcon = require(Package.Components.Icons.Player),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Background = require(Package.Components.Prompts.Styling.Background),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    IsFriend = require(Package.Components.Processors.IsFriend)
}

type Properties = {
    PartyData: Fusion.UsedAs<Types.PartyData>,
    EndTime: Fusion.UsedAs<number>,
    OnResponse: ((response: boolean) -> nil)?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = scope:Intro(12)
    local partyStates = scope:PartyDataProcessor(props)
    local mapStates = scope:QueueDataProcessor(partyStates.QueueData)

    local isLeaderFriend = scope:IsFriend(partyStates.Leader)
    local hasDifficulty = scope:IsValid(mapStates.Difficulty, "string")

    return scope:New "Frame" {
        Size = UDim2.fromOffset(640, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = props.Position or scope:Lerp(UDim2.new(0.5, 0, 0.05, 0), UDim2.new(0.5, 0, 0, 0), intro),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                [Children] = {
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,

                        [Children] = {
                            scope:Block({
                                Size = UDim2.new(1, 0, 0, 37),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingTop = UDim.new(0, 10),
                                        PaddingBottom = UDim.new(0, 10)
                                    },
                                    FriendIcon = scope:Computed(function(use, scope: typeof(scope))
                                        if use(isLeaderFriend) then
                                            return scope:Icon_26px({
                                                Icon = Images.Icons_26px.Friend,
                                                ImageTransparency = 0.5
                                            })
                                        end
                                    end),
                                    Sender = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local leader: Player? = use(partyStates.Leader)
                                            if leader then
                                                local displayName = leader.DisplayName
                                                local username = leader.Name

                                                if displayName ~= username then
                                                    return `{Utils.weight(
                                                        Utils.transparency(`{displayName} (@{username})`, 0),
                                                        "Bold"
                                                    )} has sent you a party invite!`
                                                end
                                                return `{Utils.weight(Utils.transparency(displayName, 0), "Bold")} has sent you a party invite!`
                                            end
                                        end),
                                        TextSize = 17,
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Styling = scope:Sizeless({
                                ZIndex = -100,

                                [Children] = scope:RoundFrame({
                                    Size = UDim2.fromScale(1, 1),
                                    CornerRadius = Constants.CornerRadius.Prompt,
                                    CornerPosition = Vector2.new(0.5, 0),
                                    BackgroundColor3 = Colors.Black
                                })
                            })
                        }
                    }),

                    Content = scope:Computed(function(use, scope: typeof(scope))
                        if use(partyStates.HasQueueData) then
                            return scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = props.Position,
                                AnchorPoint = props.AnchorPoint,
                                BackgroundTransparency = props.BackgroundTransparency or 0,
                                BackgroundColor3 = props.BackgroundColor3 or Colors.Black,
                                Image = scope:Fallback(mapStates.PreviewImage, ""),
                                ImageTransparency = 0.5,
                                ScaleType = Enum.ScaleType.Crop,
                                LayoutOrder = 10,

                                [Children] = {
                                    Content = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 16),

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16)
                                            },
                                            scope:CompassHeader({
                                                ImageGradient = mapStates.GamemodeGradient,
                                                GradientRotation = 90
                                            }),
                                            Text = scope:Block({
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    },
                                                    MapName = scope:StyledTextLabel({
                                                        Size = UDim2.new(0, 0, 0, 18),
                                                        AutomaticSize = Enum.AutomaticSize.X,
                                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                                            local mapName = use(mapStates.DisplayName)
                                                            local actName = use(mapStates.ActName)

                                                            if actName then
                                                                return `{mapName} - {actName}`
                                                            end
                                                            return mapName
                                                        end),
                                                        TextSize = 26,
                                                        LayoutOrder = 10
                                                    }),
                                                    Gamemode = scope:FlowLabel({
                                                        Text = mapStates.GamemodeDisplayName,
                                                        TextSize = 22,
                                                        TextGradient = mapStates.GamemodeGradient,
                                                        LayoutOrder = 20
                                                    })
                                                }
                                            }),
                                            Difficulty = scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasDifficulty) then
                                                    return scope:DifficultyButton({
                                                        Difficulty = mapStates.Difficulty,
                                                        Interactable = false,
                                                        LayoutOrder = 20
                                                    })
                                                end
                                            end)
                                        }
                                    }),
                                    Styling = scope:Sizeless({
                                        ZIndex = -100,

                                        [Children] = scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundTransparency = 0.5,

                                            [Children] = {
                                                scope:New "UIGradient" {
                                                    Color = mapStates.GamemodeGradient,
                                                    Transparency = NumberSequence.new(1, 0),
                                                    Rotation = 90
                                                }
                                            }
                                        }
                                    })
                                }
                            }
                        end
                    end),

                    Footer = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 16),

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingTop = UDim.new(0, 10),
                                        PaddingBottom = UDim.new(0, 10)
                                    },
                                    Players = scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 6),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:ForPairs(
                                                table.create(4, true),
                                                function(use, scope: typeof(scope), index: number)
                                                    local player = scope:KeyOf(partyStates.Players, index)
                                                    local hasPlayer = scope:IsValid(player, "Instance")

                                                    return index,
                                                        scope:PlayerIcon({
                                                            Size = UDim2.fromOffset(48, 48),
                                                            Player = player,

                                                            [Keys.Tooltip] = scope:PropertyOf(player, "Name"),

                                                            [Children] = {
                                                                scope:New "UICorner" {
                                                                    CornerRadius = UDim.new(0, 6)
                                                                },
                                                                scope:Stroke({
                                                                    Thickness = 2,
                                                                    Inset = 2,
                                                                    Color = scope:Switch(hasPlayer)({
                                                                        [true] = Colors.DarkGray,
                                                                        [false] = Colors.DarkerGray
                                                                    }),
                                                                    CornerRadius = UDim.new(0, 6)
                                                                })
                                                            }
                                                        })
                                                end
                                            )
                                        }
                                    }),
                                    Actions = scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            Accept = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 48),
                                                Text = scope:Fallback(props.AcceptText, "Accept"),
                                                TextSize = 20,
                                                Color = Colors.Green,

                                                [OnEvent("Activated")] = function()
                                                    props.OnResponse(true)
                                                end
                                            }),
                                            Decline = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 48),
                                                Text = scope:Fallback(props.DeclineText, "Decline"),
                                                TextSize = 20,
                                                Color = Colors.Red,
                                                LayoutOrder = 10,

                                                [OnEvent("Activated")] = function()
                                                    props.OnResponse(false)
                                                end
                                            })
                                        }
                                    })
                                }
                            }),
                            Styling = scope:Sizeless({
                                ZIndex = -100,

                                [Children] = scope:RoundFrame({
                                    Size = UDim2.fromScale(1, 1),
                                    CornerRadius = Constants.CornerRadius.Prompt,
                                    CornerPosition = Vector2.new(0.5, 1),
                                    BackgroundColor3 = Colors.Black
                                })
                            })
                        }
                    })
                }
            }),

            Styling = scope:Background({
                Gradient = mapStates.GamemodeGradient
            })
        }
    }
end
