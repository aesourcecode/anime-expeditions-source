local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    MemberCount = require(Package.Components.Menu.Guild.MemberCount),
    MemberLabel = require(Package.Components.Menu.Guild.Pages.Members.MemberLabel),
    MemberHeader = require(Package.Components.Menu.Guild.Pages.Members.MemberHeader),
    InvitePlayerPrompt = require(Package.Components.Menu.Guild.Pages.Members.InvitePlayerPrompt),
    ManageRolePrompt = require(Package.Components.Menu.Guild.Pages.Members.ManageRolePrompt),
    GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember),
    GuildMemberSorter = require(Package.Components.Processors.Sorters.GuildMembers),
    GuildMemberSearcher = require(Package.Components.Processors.Searchers.GuildMembers)
}

type Properties = {
    GuildStates: GuildProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(0, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 12),
    LayoutOrder = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local guildStates = props.GuildStates

    -- States
    local sorter = scope:Value("Role")
    local searchText = scope:Value("")
    local isSorterReversed = scope:Value(false)
    local isManagementEnabled = scope:Value(false)

    local searchedMembers = scope:GuildMemberSearcher({
        GuildStates = guildStates,
        Text = searchText
    })
    local sortedMembers = scope:GuildMemberSorter({
        MemberStates = searchedMembers,
        Sorter = sorter,
        Reversed = isSorterReversed
    })
    local searchedMemberCount = scope:Length(sortedMembers)
    local hasFooter = scope:Or(guildStates.LocalMemberStates.CanInvite, guildStates.LocalMemberStates.CanKick)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Functions
    scope:BindAction("PromptInvitePlayer", function()
        scope:InvitePlayerPrompt({
            GuildStates = guildStates,
            OnConfirm = function(username: string)
                Actions.SendGuildInvite(username)
            end
        })
    end)
    scope:BindAction("PromptKickConfirmation", function(userId: number, username: string)
        scope:ConfirmationPrompt({
            Title = "Kick Confirmation",
            Icon = Images.Icons_26px.Close,
            Text = `Are you sure you would like to kick {Utils.weight(username, "ExtraBold")}?`,
            SubText = `(User ID: {userId})`,
            DelayTime = 1,

            DeclineText = "Kick",
            OnDecline = function()
                Actions.KickGuildMember(userId)
            end,
            OnCancel = function() end
        })
    end)
    scope:BindAction("PromptRoleManagement", function(memberStates: GuildMemberProcessor.State)
        scope:ManageRolePrompt({
            MemberStates = memberStates,
            LocalMemberStates = guildStates.LocalMemberStates,
            OnRoleChange = function(newRole: string)
                Actions.ChangeGuildMemberRole(peek(memberStates.UserId), newRole)
            end
        })
    end)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 24), intro),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Header = scope:Block({
                Size = UDim2.new(1, 0, 0, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 10,

                [Children] = scope:GlowTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = "Member List",
                    TextSize = 28,
                    TextGradient = gradient,
                    StrokeColor = guildStates.StrokeColor,
                    GlowGradient = guildStates.GlowGradient,
                    GradientRotation = 90
                })
            }),

            MemberCount = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:MemberCount({
                        Value = guildStates.MemberCount,
                        MaxValue = guildStates.MaxMemberCount
                    }),
                    Tip = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Unlock more member slots by leveling up your guild!",
                        TextSize = 20,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextTransparency = 0.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),

            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Header = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:TextBox({
                                Size = UDim2.fromOffset(0, 44),
                                PlaceholderText = "Search...",
                                Text = searchText,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                            -- scope:PrimaryButton { Size = UDim2.new(0, 80, 1, 0), Color =
                            -- Colors.Gray, Icon = Images.Icons_26px.Filter, LayoutOrder =
                            -- 10,

                            --  [Keys.Tooltip] = "Filters", [OnEvent "Activated"] =
                            --  function()

                            --  end, },
                        },
                        Styling = scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = Constants.CornerRadius.Block,
                            CornerPosition = Vector2.new(0.5, 0)
                        })
                    }),
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,
                        LayoutOrder = 30,

                        ItemCount = searchedMemberCount,
                        ItemHeight = 54,
                        ItemPadding = 4,
                        PaddingTop = UDim.new(0, 28),

                        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                            local userId = scope:KeyOf(sortedMembers, index)
                            local memberStates = scope:GuildMemberProcessor({
                                UserID = userId,
                                GuildData = guildStates.Data
                            })

                            return scope:MemberLabel({
                                UserID = userId,
                                MemberStates = memberStates,
                                LocalMemberStates = guildStates.LocalMemberStates,
                                Management = isManagementEnabled,
                                Gradient = guildStates.BrightGradient,

                                OnKick = function()
                                    Actions.PromptKickConfirmation(peek(userId), peek(memberStates.Username))
                                end,
                                OnManageRole = function()
                                    Actions.PromptRoleManagement(memberStates)
                                end
                            })
                        end,

                        Overlay = scope:MemberHeader({
                            SelectedSorter = sorter,
                            Reversed = isSorterReversed,
                            Management = isManagementEnabled,
                            OnSorterActivated = function(activated: string)
                                if peek(sorter) == activated then
                                    isSorterReversed:set(not peek(isSorterReversed))
                                else
                                    sorter:set(activated)
                                    isSorterReversed:set(false)
                                end
                            end
                        }),
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),

            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(hasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 30,

                        [Children] = {
                            Invite = scope:Computed(function(use, scope: typeof(scope))
                                if use(guildStates.LocalMemberStates.CanInvite) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Text = "Invite Player",
                                        TextSize = 22,
                                        Gradient = guildStates.BrightGradient,

                                        [OnEvent("Activated")] = Actions.PromptInvitePlayer
                                    })
                                end
                            end),
                            Kick = scope:Computed(function(use, scope: typeof(scope))
                                if use(guildStates.LocalMemberStates.CanKick) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Text = scope:Switch(isManagementEnabled)({
                                            [false] = "Manage Members",
                                            [true] = "Stop Managing"
                                        }),
                                        TextSize = 22,
                                        Color = Colors.Gray,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = function()
                                            isManagementEnabled:set(not peek(isManagementEnabled))
                                        end
                                    })
                                end
                            end)
                        }
                    })
                end
            end)
        }
    }))
end
