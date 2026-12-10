local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TitleLabel = require(Package.Components.Labels.Title),
    PlayerIcon = require(Package.Components.Icons.Player),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    IsFriend = require(Package.Components.Processors.IsFriend),
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
}

type Properties = StyledBlock.Properties & ButtonBase.Properties & {
    UserId: Fusion.UsedAs<number>?,
    Player: Fusion.UsedAs<Player>,
    Leader: Fusion.UsedAs<boolean>?,
    Selected: Fusion.UsedAs<boolean>?,

    OnAccept: Fusion.UsedAs<(player: Player) -> ()>?,
    OnInvite: Fusion.UsedAs<(player: Player) -> ()>?,
    OnKick: Fusion.UsedAs<(player: Player) -> ()>?,
    AcceptText: Fusion.UsedAs<string>?,
    InviteText: Fusion.UsedAs<string>?,
    KickText: Fusion.UsedAs<string>?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 96),
    AutomaticSize = Enum.AutomaticSize.None,
    BackgroundColor3 = Colors.DarkerGray,
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 4),
    CornerRadius = UDim.new(0, 6),
    Interactable = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local userInfo = scope:UserInfoFromUserID(props.UserId)
    local username = scope:Fallback(scope:PropertyOf(props.Player, "Name"), userInfo.Username)
    local displayName = scope:Fallback(scope:PropertyOf(props.Player, "DisplayName"), userInfo.DisplayName)
    local hasPlayer = scope:Or(scope:IsValid(props.Player), scope:IsValid(props.UserId))
    local isFriend = scope:IsFriend(props.Player or props.UserId)

    local hasDisplayName = scope:Computed(function(use, scope: typeof(scope))
        return use(displayName) ~= use(username)
    end)

    -- Public Data
    local playerLevel = scope:TKeyOf(Dependencies.PlayerOverheadData, { props.Player, "Level" })
    local equippedBanner = scope:TKeyOf(Dependencies.PlayerOverheadData, {
        props.Player,
        "ProfileData",
        "EquippedBanner"
    }, "DefaultBanner")
    local profileBannerStates = scope:ProfileBannerProcessor({
        Asset = equippedBanner
    })

    -- Title
    local titleData = scope:KeyOf(Dependencies.PlayerOverheadData, props.Player, "TitleData")
    local hasTitle = scope:IsValid(titleData)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,
        Interactable = true,

        Content = {
            props.Content,

            Left = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},

                    scope:PlayerIcon({
                        Size = UDim2.new(1, -16, 1, -16),
                        Player = props.Player,
                        UserId = props.UserId,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                -- Color = Colors.DarkGray,
                                CornerRadius = props.CornerRadius
                            }),

                            Level = scope:StyledTextLabel({
                                Size = UDim2.new(1, 0, 0, 20),
                                Position = UDim2.new(0, 0, 1, -4),
                                AnchorPoint = Vector2.yAxis,
                                Text = scope:Output(string.format, `Lvl %i`, playerLevel),
                                TextSize = 16,
                                TextGradient = Colors.Gradients.BrightYellow,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                RichText = false,
                                LayoutOrder = 20
                            })
                        }
                    })
                }
            }),
            Center = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = scope:Switch(hasTitle)({
                            Default = UDim.new(0, 8),
                            [true] = UDim.new(0, 16)
                        })
                    },
                    Title = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasTitle) then
                            return
                        end

                        return {
                            scope:TitleLabel({
                                Data = titleData,

                                [Children] = scope:New "UIScale" {
                                    Scale = 16 / 24
                                }
                            }),
                            Padding = scope:New "Frame" {
                                Size = UDim2.fromOffset(0, 4),
                                LayoutOrder = 4
                            }
                        }
                    end),
                    Center = scope:Block({
                        Size = UDim2.new(1, 0, 0, 24),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 5,

                        [Children] = {
                            DisplayName = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Fallback(displayName, "Empty"),
                                TextSize = 24,
                                TextTransparency = scope:Switch(hasPlayer)({
                                    [true] = 0,
                                    [false] = 0.75
                                }),
                                TextTruncate = Enum.TextTruncate.SplitWord
                            }),
                            FriendIcon = scope:Computed(function(use, scope: typeof(scope))
                                if use(isFriend) then
                                    return scope:Icon_26px({
                                        Icon = Images.Icons_26px.Friend,
                                        ImageTransparency = 0.5,
                                        LayoutOrder = 10,

                                        [Keys.Tooltip] = "Friend",
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0)
                                    })
                                end
                            end)
                        }
                    }),
                    Username = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasDisplayName) then
                            return scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local username = use(username)
                                    return `@{username}`
                                end),
                                TextSize = 16,
                                TextTruncate = Enum.TextTruncate.SplitWord,
                                TextTransparency = scope:Lerp(0.5, 0.25, buttonStates.SelectionSpring),
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        end
                    end)
                }
            }),
            Right = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 18),
                        PaddingBottom = UDim.new(0, 18),
                        PaddingLeft = UDim.new(0, 18),
                        PaddingRight = UDim.new(0, 18)
                    },
                    LeaderIcon = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Leader) then
                            return scope:Block({
                                Size = UDim2.fromOffset(44, 44),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.5,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                [Keys.Tooltip] = "Party Leader",

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Crown,

                                        [Children] = scope:New "UIGradient" {
                                            Color = Colors.Gradients.Yen,
                                            Rotation = 45
                                        }
                                    })
                                }
                            })
                        end
                    end),
                    Invite = scope:Computed(function(use, scope: typeof(scope))
                        local onInvite = use(props.OnInvite)
                        if onInvite then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(48, 48),
                                Icon = Images.Icons_26px.Add,
                                Color = Colors.Green,

                                [Keys.Tooltip] = scope:Fallback(props.InviteText, "Invite Player"),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = function()
                                    onInvite(peek(props.Player))
                                end
                            })
                        end
                    end),
                    Kick = scope:Computed(function(use, scope: typeof(scope))
                        local onKick = use(props.OnKick)
                        if onKick then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(48, 48),
                                Icon = Images.Icons_26px.Close,
                                Color = Colors.Red,

                                [Keys.Tooltip] = scope:Fallback(props.KickText, "Remove Player"),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = function()
                                    onKick(peek(props.Player))
                                end
                            })
                        end
                    end),
                    Accept = scope:Computed(function(use, scope: typeof(scope))
                        local onAccept = use(props.OnAccept)
                        if onAccept then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(48, 48),
                                Icon = Images.Icons_26px.Check,
                                Color = Colors.Green,

                                [Keys.Tooltip] = scope:Fallback(props.AcceptText, "Accept Invite"),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = function()
                                    onAccept(peek(props.Player))
                                end
                            })
                        end
                    end)
                }
            })
        },
        Styling = {
            props.Styling,

            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                BackgroundTransparency = 1,
                Interactable = props.Interactable,
                DisableScaling = true
            }))),
            Fill = scope:DarkGrayBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 4), buttonStates.Spring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                CornerRadius = props.CornerRadius,
                ZIndex = -10,

                Styling = {
                    ProfileBanner = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPlayer) then
                            return scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                Image = profileBannerStates.Image,
                                ImageTransparency = scope:Lerp(0.65, 0.35, buttonStates.HoverSelectionSpring),
                                ScaleType = Enum.ScaleType.Crop,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(0, 1)
                                    }
                                }
                            })
                        end
                    end),
                    Hover = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Lerp(1, 0.5, buttonStates.HoverSpring),
                        ZIndex = -10,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    },
                    Selected = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Selected) then
                            return scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.White,
                                CornerRadius = props.CornerRadius
                            })
                        end
                    end),
                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        Gradient = profileBannerStates.Gradient,
                        CornerRadius = props.CornerRadius
                    })
                }
            })
        }
    }))
end
