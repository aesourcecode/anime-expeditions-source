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

local GuildAnnouncementProcessor = require(Package.Components.Processors.Guild.GuildAnnouncement)
local GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ItemLabel = require(Package.Components.Labels.ItemLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MemberIcon = require(Package.Components.Menu.Guild.Pages.Members.MemberIcon),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}

type Properties = ThemedBlock.Properties & {
    AnnouncementStates: GuildAnnouncementProcessor.State,
    Latest: Fusion.UsedAs<boolean>?,
    LocalMemberStates: GuildMemberProcessor.State?,
    Management: Fusion.UsedAs<boolean>?,
    OnClear: () -> (),
    OnPin: () -> ()
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8),
    Theme = "DarkGray"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local localMemberStates = props.LocalMemberStates
    local announcementStates = props.AnnouncementStates

    local isImportant = scope:Or(props.Latest, announcementStates.Pinned)

    return scope:ThemedBlock(Utils.merge(props, {
        Size = scope:Switch(isImportant)({
            Default = UDim2.new(1, 0, 0, 64),
            [true] = UDim2.new(1, 0, 0, 80)
        }),
        BackgroundTransparency = scope:Switch(isImportant)({
            Default = 0.5,
            [true] = 0
        }),
        StrokeTransparency = scope:Switch(isImportant)({
            Default = 1,
            [true] = 0.25
        }),

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            Icon = scope:Block({
                Size = UDim2.new(0, 64, 0, 64),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = {
                    scope:MemberIcon({
                        Size = UDim2.fromOffset(64, 64),
                        MemberStates = announcementStates
                    })
                }
            }),
            Content = scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Tag = scope:Computed(function(use, scope: typeof(scope))
                        if use(isImportant) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Switch(announcementStates.Pinned)({
                                    Default = "LATEST ANNOUNCEMENT",
                                    [true] = "PINNED ANNOUNCEMENT"
                                }),
                                TextSize = 16,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextGradient = announcementStates.Gradient,
                                GradientRotation = 90,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
                            })
                        end
                    end),
                    Message = scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Output(string.format, `"%s"`, announcementStates.Message),
                        TextSize = 22,
                        TextTransparency = scope:Switch(isImportant)({
                            Default = 0.35,
                            [true] = 0.25
                        }),
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10
                    }),
                    Info = scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = announcementStates.FormattedInfo,
                        TextSize = 18,
                        TextTransparency = 0.5,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        LayoutOrder = 20
                    })
                }
            }),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Management) then
                    return scope:Block({
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = UDim.new(0, 12)
                            },
                            Pin = scope:PrimaryButton({
                                Size = UDim2.fromOffset(40, 40),
                                Icon = Images.Icons_26px.Pin,
                                Gradient = scope:Switch(announcementStates.Pinned)({
                                    Default = Colors.Gradients.Grey,
                                    [true] = announcementStates.Gradient
                                }),
                                Disabled = scope:Not(localMemberStates.CanManageAnnouncements),

                                [Keys.Tooltip] = scope:Switch(announcementStates.Pinned)({
                                    Default = "Pin Announcement",
                                    [true] = "Unpin Announcement"
                                }),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = props.OnPin
                            }),
                            Clear = scope:PrimaryButton({
                                Size = UDim2.fromOffset(40, 40),
                                Icon = Images.Icons_26px.Close,
                                Gradient = Colors.Gradients.Red,
                                Disabled = scope:Not(localMemberStates.CanManageAnnouncements),
                                LayoutOrder = 10,

                                [Keys.Tooltip] = "Clear Announcement",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [OnEvent("Activated")] = props.OnClear
                            })
                        }
                    })
                end
            end)
        }
    }))
end
