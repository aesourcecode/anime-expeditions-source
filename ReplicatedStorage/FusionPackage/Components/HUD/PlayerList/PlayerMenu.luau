local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PlayerIcon = require(Package.Components.Icons.Player),
    TitleLabel = require(Package.Components.Labels.Title),
    IsFriend = require(Package.Components.Processors.IsFriend),
    IsBlocked = require(Package.Components.Processors.IsBlocked),
    PartyData = require(Package.Components.Processors.PartyData),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner),
    PlayerMenuButton = require(Package.Components.HUD.PlayerList.PlayerMenuButton)
}

type Properties = StyledBlock.Properties & {
    Player: Fusion.UsedAs<Player>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(300, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.new(1, -8, 0, 8),
    AnchorPoint = Vector2.xAxis,
    BackgroundColor3 = Colors.RobloxBlack,
    BackgroundTransparency = 0.3,
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local player = props.Player
    local localPlayer = Players.LocalPlayer
    local isLocalPlayer = scope:IsEqual(player, localPlayer)
    local isFriend = scope:IsFriend(player)
    local isBlocked = scope:IsBlocked(player)

    local partyStates = scope:PartyData({})

    -- Profile Banner
    local equippedBanner =
        scope:TKeyOf(Dependencies.PlayerOverheadData, { player, "ProfileData", "EquippedBanner" }, "DefaultBanner")
    local profileBannerStates = scope:ProfileBannerProcessor({
        Asset = equippedBanner
    })

    -- Title
    local titleData = scope:KeyOf(Dependencies.PlayerOverheadData, props.Player, "TitleData")
    local hasTitle = scope:IsValid(titleData)

    local actions = scope:Switch(isLocalPlayer)({
        [false] = scope:Computed(function(use, scope: typeof(scope))
            local output = { "ViewProfile" }
            if use(isFriend) then
                table.insert(output, 1, "RemoveFriend")
            else
                table.insert(output, 1, "AddFriend")
            end
            if use(isBlocked) then
                table.insert(output, "Unblock")
            else
                table.insert(output, "Block")
            end
            if use(partyStates.IsLeader) then
                local players = use(partyStates.Players) or {}
                local player = use(player)

                if table.find(players, player) then
                    table.insert(output, 2, "KickParty")
                else
                    table.insert(output, 2, "InviteParty")
                end
            end
            table.insert(output, "ViewAvatar")
            return output
        end),
        [true] = { "ViewProfile", "ViewAvatar" }
    })
    local actionCount = scope:Length(actions)

    -- Functions
    local function onActionActivated(action: string)
        Actions[`PlayerList_{action}`](peek(player))
        Actions.PlayerList_UnselectPlayer()
    end

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            props.Content,

            Header = scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 80),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:PlayerIcon({
                        Size = UDim2.fromOffset(96, 96),
                        Player = props.Player,
                        ThumbnailSize = Enum.ThumbnailSize.Size100x100,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.2, 0),
                                NumberSequenceKeypoint.new(0.8, 0),
                                NumberSequenceKeypoint.new(1, 1)
                            })
                        }
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Title = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasTitle) then
                                    return
                                end

                                return scope:TitleLabel({
                                    Data = titleData,

                                    [Children] = scope:New "UIScale" {
                                        Scale = 14 / 24
                                    }
                                })
                            end),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:PropertyOf(props.Player, "DisplayName"),
                                TextSize = 22,
                                StrokeTransparency = 0.5,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                StrokeThickness = scope:Switch(profileBannerStates.HasAsset)({
                                    [false] = 0
                                }),
                                TextTruncate = Enum.TextTruncate.SplitWord,
                                FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Output(string.format, "@%s", scope:PropertyOf(props.Player, "Name")),
                                TextSize = 16,
                                TextTransparency = 0.25,
                                StrokeTransparency = 0.5,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                StrokeThickness = scope:Switch(profileBannerStates.HasAsset)({
                                    [false] = 0
                                }),
                                FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
                                LayoutOrder = 20
                            })
                        }
                    })
                },
                Styling = {
                    Banner = scope:RoundFrame({
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(
                            profileBannerStates.Image,
                            "rbxasset://textures/ui/PlayerList/NewAvatarBackground.png"
                        ),
                        ImageTransparency = 0.25,
                        ScaleType = Enum.ScaleType.Crop,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 0)
                    })
                }
            }),
            scope:Block(Utils.merge(props, {
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 10,

                [Children] = {
                    scope:ForPairs(scope:StableKeys(actions), function(use, scope: typeof(scope), index: number)
                        local action = scope:KeyOf(actions, index)
                        local isRounded = scope:IsEqual(index, actionCount)

                        return index,
                            scope:PlayerMenuButton({
                                Action = action,
                                CornerRadius = scope:Switch(isRounded)({
                                    [false] = UDim.new(),
                                    [true] = props.CornerRadius
                                }),
                                CornerPosition = Vector2.new(0.5, 1),

                                [OnEvent("Activated")] = function()
                                    onActionActivated(peek(action))
                                end
                            })
                    end)
                }
            }))
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = scope:New "UICorner" {
                CornerRadius = props.CornerRadius
            }
        },
        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:Lerp(0.5, 1, scope:DeviceScale())
            }
        }
    }))
end
