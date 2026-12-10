local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ItemLabel = require(Package.Components.Labels.ItemLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MemberIcon = require(Package.Components.Menu.Guild.Pages.Members.MemberIcon),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}

type Properties = {
    UserID: Fusion.UsedAs<number>,
    MemberStates: GuildMemberProcessor.State,
    LocalMemberStates: GuildMemberProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Management: Fusion.UsedAs<boolean>?,
    OnKick: () -> (),
    OnManageRole: () -> (),
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)
    local memberStates = props.MemberStates
    local localMemberStates: GuildMemberProcessor.State = props.LocalMemberStates or {}

    local isOwner = scope:IsEqual(memberStates.Role, "Owner")
    local isSelf = scope:IsEqual(memberStates.UserId, localMemberStates.UserId)
    local isManagementAllowed = scope:Computed(function(use, scope: typeof(scope))
        local roleIndex = use(memberStates.RoleIndex) or 1
        local localRoleIndex = use(localMemberStates.RoleIndex) or 1
        return localRoleIndex > roleIndex
    end)

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 54),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 6),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:MemberIcon({
                MemberStates = memberStates
            }),
            Name = scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    FriendIcon = scope:Computed(function(use, scope: typeof(scope))
                        if use(memberStates.Friend) then
                            return scope:Icon_26px({
                                Icon = Images.Icons_26px.Friend,
                                ImageTransparency = 0.5,

                                [Keys.Tooltip] = "Friend",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0)
                            })
                        end
                    end),
                    Text = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = memberStates.NameLabel,
                        TextSize = 22,
                        TextTransparency = 0.25,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            Role = scope:Block({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 20,

                [Children] = {
                    OwnerIcon = scope:Computed(function(use, scope: typeof(scope))
                        if use(isOwner) then
                            return scope:Icon_26px({
                                Icon = Images.Icons_26px.Crown,

                                [Children] = scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = props.Gradient or Colors.Gradients.Legendary
                                    }),
                                    Rotation = 45
                                }
                            })
                        end
                    end),
                    Text = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = memberStates.Role,
                        TextSize = 18,
                        TextTransparency = 0.5,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.new(0, 160, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 30,

                [Children] = {
                    Management = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Management) then
                            return {
                                Role = scope:Computed(function(use, scope: typeof(scope))
                                    local isAllowed = scope:And(isManagementAllowed, localMemberStates.CanEditRole)

                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(40, 40),
                                        Icon = Images.Icons_26px.Settings,
                                        Gradient = Colors.Gradients.Grey,
                                        Disabled = scope:Not(isAllowed),

                                        [Keys.Tooltip] = scope:Switch(isAllowed)({
                                            [true] = "Manage Role",
                                            [false] = "No Permission"
                                        }),
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [OnEvent("Activated")] = props.OnManageRole
                                    })
                                end),
                                Kick = scope:Computed(function(use, scope: typeof(scope))
                                    local isAllowed = scope:And(isManagementAllowed, localMemberStates.CanKick)

                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(40, 40),
                                        Icon = Images.Icons_26px.Close,
                                        Gradient = Colors.Gradients.Red,
                                        Disabled = scope:Not(isAllowed),
                                        LayoutOrder = 10,

                                        [Keys.Tooltip] = scope:Switch(isAllowed)({
                                            [true] = "Kick Member",
                                            [false] = "No Permission"
                                        }),
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [OnEvent("Activated")] = props.OnKick
                                    })
                                end)
                            }
                        end
                    end),
                    Gold = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.Management) then
                            return scope:ItemLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local gold = use(memberStates.Gold) or 0
                                    return Utils.formatNumber(gold)
                                end),
                                TextSize = 18,
                                TextTransparency = 0.5,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                Item = "Gold"
                            })
                        end
                    end)
                }
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.DarkerGray,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                },
                scope:Computed(function(use, scope: typeof(scope))
                    if use(isSelf) then
                        return scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.DarkGray,
                            Transparency = 0,
                            CornerRadius = props.CornerRadius
                        })
                    end
                end)
            }
        }
    })
end
