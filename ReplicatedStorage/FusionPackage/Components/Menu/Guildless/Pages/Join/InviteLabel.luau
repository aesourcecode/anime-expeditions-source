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
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MemberIcon = require(Package.Components.Menu.Guild.Pages.Members.MemberIcon),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    GuildProcessor = require(Package.Components.Processors.Guild),
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID)
}

type Properties = {
    InviteData: Fusion.UsedAs<{
        GuildId: string,
        Name: string,
        Image: string,
        Motto: string,
        Level: number,
        From: number
    }>,
    OnResponse: (isAccepting: boolean) -> (),
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)

    -- States
    local imageAssetId = scope:KeyOf(props.InviteData, "Image")
    local inviteStates = {
        GuildId = scope:KeyOf(props.InviteData, "GuildId"),
        Name = scope:KeyOf(props.InviteData, "Name"),
        Image = scope:Computed(function(use, scope: typeof(scope))
            local imageAssetId = use(imageAssetId)
            return `rbxassetid://{imageAssetId}`
        end),
        Motto = scope:KeyOf(props.InviteData, "Motto"),
        Level = scope:KeyOf(props.InviteData, "Level"),
        From = scope:KeyOf(props.InviteData, "From")
    }
    local senderInfo = scope:UserInfoFromUserID(inviteStates.From)

    -- Styling

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 64),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8)
            },
            scope:GuildIcon({
                Size = UDim2.fromScale(1, 1),
                GuildStates = inviteStates,
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.5,
                StrokeColor3 = Colors.DarkGray,
                CornerRadius = UDim.new(0, 6)
            }),
            Name = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local name = use(inviteStates.Name)
                    return `[{name}]`
                end),
                TextSize = 22,
                TextTransparency = 0.25,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Level = scope:StyledTextLabel({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Output(string.format, "Lvl %i", inviteStates.Level),
                TextSize = 18,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 20
            }),
            Sender = scope:StyledTextLabel({
                Size = UDim2.fromOffset(240, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Output(string.format, "@%s", senderInfo.DisplayName),
                TextSize = 18,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextTruncate = Enum.TextTruncate.AtEnd,
                LayoutOrder = 30
            }),
            Actions = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 40,

                [Children] = {
                    Accept = scope:PrimaryButton({
                        Size = UDim2.fromOffset(48, 48),
                        Icon = Images.Icons_26px.Check,
                        Gradient = Colors.Gradients.Green,

                        [Keys.Tooltip] = "Accept Invite",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [OnEvent("Activated")] = function()
                            props.OnResponse(true)
                        end
                    }),
                    Decline = scope:PrimaryButton({
                        Size = UDim2.fromOffset(48, 48),
                        Icon = Images.Icons_26px.Close,
                        Gradient = Colors.Gradients.Red,
                        LayoutOrder = 10,

                        [Keys.Tooltip] = "Decline Invite",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [OnEvent("Activated")] = function()
                            props.OnResponse(false)
                        end
                    })
                }
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.DarkerGray,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    })
end
