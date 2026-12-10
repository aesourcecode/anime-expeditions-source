local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local GuildAnnouncementProcessor = require(Package.Components.Processors.Guild.GuildAnnouncement)
local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    MemberCount = require(Package.Components.Menu.Guild.MemberCount),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    AnnouncementLabel = require(Package.Components.Menu.Guild.Pages.Home.AnnouncementLabel),
    SendAnnouncementPrompt = require(Package.Components.Menu.Guild.Pages.Home.SendAnnouncementPrompt),
    GuildAnnouncementProcessor = require(Package.Components.Processors.Guild.GuildAnnouncement)
}

type Properties = Block.Properties & {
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
    local guildStates: GuildProcessor.State = props.GuildStates

    -- States
    local isManagementEnabled = scope:Value(false)
    local announcementKeys = scope:Computed(function(use, scope: typeof(scope))
        local announcements = use(guildStates.OrderedAnnouncements) or {}
        local output = {}

        for index in announcements do
            table.insert(output, index)
        end
        return output
    end)
    local announcementCount = scope:Length(guildStates.OrderedAnnouncements)
    local isAnnouncementsEmpty = scope:IsEqual(announcementCount, 0)
    local hasFooter =
        scope:Or(guildStates.LocalMemberStates.CanAnnounce, guildStates.LocalMemberStates.CanManageAnnouncements)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Functions
    local function promptSendAnnouncement()
        scope:SendAnnouncementPrompt({
            GuildStates = guildStates,
            OnConfirm = function(text: string)
                Actions.SendGuildAnnouncement(text)
            end
        })
    end
    local function promptClearAnnouncementConfirmation(announcementStates: GuildAnnouncementProcessor.State)
        scope:ConfirmationPrompt({
            Title = "Clear Confirmation",
            Text = announcementStates.Message,
            SubText = announcementStates.FormattedInfo,
            Icon = Images.Icons_26px.Close,

            DeclineText = "Confirm",
            OnDecline = function()
                Actions.ClearGuildAnnouncement(peek(announcementStates.ID))
            end,
            OnCancel = function() end
        })
    end
    local function promptPinAnnouncementConfirmation(announcementStates: GuildAnnouncementProcessor.State)
        local action = if peek(announcementStates.Pinned) then "Unpin" else "Pin"
        scope:ConfirmationPrompt({
            Title = `{action} Confirmation`,
            Text = announcementStates.Message,
            SubText = announcementStates.FormattedInfo,
            Icon = Images.Icons_26px.Pin,

            AcceptText = "Confirm",
            OnAccept = function()
                Actions.PinGuildAnnouncement(peek(announcementStates.ID))
            end,
            OnCancel = function() end
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 12), intro),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:GuildIcon({
                        GuildStates = guildStates
                    }),

                    Text = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 2),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Name = scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local name = use(guildStates.Name) or "???"
                                    return `[{name}]`
                                end),
                                TextSize = 32,
                                TextGradient = gradient,
                                StrokeColor = guildStates.StrokeColor,
                                GlowGradient = guildStates.GlowGradient,
                                GradientRotation = 90
                            }),
                            Owner = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local ownerUsername = use(guildStates.OwnerUsername)
                                    return `Owned by @{ownerUsername}`
                                end),
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextSize = 20,
                                TextTransparency = 0.5,
                                LayoutOrder = 10
                            }),
                            Motto = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local motto = use(guildStates.Motto)
                                    return `"{motto}"`
                                end),
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold, Enum.FontStyle.Italic),
                                TextSize = 20,
                                TextTransparency = 0.25,
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = 20,

                                [Children] = scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 4)
                                }
                            })
                        }
                    })
                }
            }),

            LevelDisplay = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 16)
                    },
                    Level = scope:StyledBlock({
                        Size = UDim2.fromOffset(100, 32),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local level = use(guildStates.Level) or 0
                                    return `Level {level}`
                                end),
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        },
                        Styling = scope:StyledFrame({})
                    }),

                    scope:LabeledBar({
                        Size = UDim2.new(1, 0, 0, 16),
                        Color = gradient,
                        BackgroundColor = Colors.DarkerGray,
                        Progress = scope:Computed(function(use, scope: typeof(scope))
                            local exp = use(guildStates.Exp) or 0
                            local maxExp = use(guildStates.MaxExp) or 1500
                            return exp / maxExp
                        end),
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local exp = use(guildStates.Exp) or 0
                            local maxExp = use(guildStates.MaxExp) or 1500
                            return `{Utils.formatNumber(exp)}/{Utils.formatNumber(maxExp)} Guild EXP`
                        end),
                        TextSize = 20,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        BackgroundColor3 = Colors.DarkerGray,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    }),

                    MemberCount = scope:MemberCount({
                        Value = guildStates.MemberCount,
                        MaxValue = guildStates.MaxMemberCount,
                        LayoutOrder = 20
                    })
                }
            }),

            AnnouncementsHeader = scope:Block({
                Size = UDim2.new(1, 0, 0, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 20,

                [Children] = {
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Guild Announcements",
                        TextSize = 28,
                        TextGradient = gradient,
                        StrokeColor = guildStates.StrokeColor,
                        GlowGradient = guildStates.GlowGradient,
                        GradientRotation = 90
                    })
                }
            }),

            Announcements = scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                LayoutOrder = 30,

                Content = {
                    scope:ForPairs(guildStates.OrderedAnnouncements, function(use, scope: typeof(scope), index: number)
                        local announcementData = scope:KeyOf(guildStates.OrderedAnnouncements, index)
                        local announcementStates = scope:GuildAnnouncementProcessor({
                            AnnouncementData = announcementData,
                            GuildStates = guildStates
                        })

                        return index,
                            scope:AnnouncementLabel({
                                Latest = index == 1,
                                AnnouncementStates = announcementStates,
                                LocalMemberStates = guildStates.LocalMemberStates,
                                Management = isManagementEnabled,

                                OnPin = function()
                                    promptPinAnnouncementConfirmation(announcementStates)
                                end,
                                OnClear = function()
                                    promptClearAnnouncementConfirmation(announcementStates)
                                end
                            })
                    end)
                },
                Overlay = {
                    Empty = scope:Computed(function(use, scope: typeof(scope))
                        if not use(isAnnouncementsEmpty) then
                            return
                        end

                        return scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.5,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(0, 6)
                                },
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "No Announcements",
                                    TextSize = 20,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        })
                    end)
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),

            Footer = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasFooter) then
                    return
                end

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 40,

                    [Children] = {
                        Send = scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 56),
                            Text = "Send Announcement",
                            TextSize = 22,
                            Gradient = guildStates.BrightGradient,
                            Disabled = scope:Not(guildStates.LocalMemberStates.CanAnnounce),

                            [OnEvent("Activated")] = promptSendAnnouncement
                        }),
                        Management = scope:Computed(function(use, scope: typeof(scope))
                            if use(guildStates.LocalMemberStates.CanManageAnnouncements) then
                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 56),
                                    Text = scope:Switch(isManagementEnabled)({
                                        [false] = "Manage Announcements",
                                        [true] = "Stop Managing"
                                    }),
                                    TextSize = 22,
                                    Color = Colors.Gray,

                                    [OnEvent("Activated")] = function()
                                        isManagementEnabled:set(not peek(isManagementEnabled))
                                    end
                                })
                            end
                        end)
                    }
                })
            end)
        }
    }))
end
