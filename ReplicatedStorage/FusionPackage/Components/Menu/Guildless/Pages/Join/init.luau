local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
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
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    InviteLabel = require(Package.Components.Menu.Guildless.Pages.Join.InviteLabel),
    InviteHeader = require(Package.Components.Menu.Guildless.Pages.Join.InviteHeader)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 12),
    LayoutOrder = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedPage = scope:GetState("Guildless_SelectedPage")
    local invites = scope:KeyOf(Dependencies.SessionData, "PendingGuildInvites")
    local inviteCount = scope:Length(invites)
    local isEmpty = scope:IsEqual(inviteCount, 0)

    local orderedInvites = scope:Computed(function(use, scope: typeof(scope))
        local invites = use(invites) or {}
        local output = {}

        for guildId, inviteData in invites do
            table.insert(output, inviteData)
        end
        table.sort(output, function(a, b)
            local expireA, expireB = a.ExpiresAt or 0, b.ExpiresAt or 0
            if expireA ~= expireB then
                return expireA < expireB
            end
            return a.Name < b.Name
        end)
        return output
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Functions
    local function promptResponseConfirmation(isAccepting: boolean, inviteData)
        local response = if isAccepting then "Accept" else "Decline"
        local icon = if isAccepting then Images.Icons_26px.Check else Images.Icons_26px.Close
        local name, guildId = inviteData.Name, inviteData.GuildId

        scope:ConfirmationPrompt({
            Title = `{response} Confirmation`,
            Icon = icon,
            Text = `Are you sure you would like to {string.lower(response)} this guild invite?`,
            SubText = `[{name}]'s Guild Invite`,

            OnAccept = if isAccepting
                then function()
                    Actions.AcceptGuildInvite(guildId)
                end
                else nil,
            OnDecline = if not isAccepting
                then function()
                    Actions.DeclineGuildInvite(guildId)
                end
                else nil,
            OnCancel = function() end
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 24)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "All of your incoming guild invites are shown here!",
                        TextSize = 22,
                        TextTransparency = 0.5,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                }
            }),

            Content = scope:DarkGrayVirtualScroller({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                LayoutOrder = 30,

                ItemCount = inviteCount,
                ItemHeight = 54,
                ItemPadding = 4,
                PaddingTop = UDim.new(0, 24),

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local inviteData = scope:KeyOf(orderedInvites, index)

                    return scope:InviteLabel({
                        InviteData = inviteData,

                        OnResponse = function(isAccepting: boolean)
                            promptResponseConfirmation(isAccepting, peek(inviteData))
                        end
                    })
                end,

                Overlay = {
                    scope:InviteHeader({}),

                    EmptyLabel = scope:Computed(function(use, scope: typeof(scope))
                        if use(isEmpty) then
                            return scope:StyledBlock({
                                Size = UDim2.new(1, 0, 0, 240),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                Content = {
                                    scope:Icon_26px({
                                        Size = UDim2.fromOffset(52, 52),
                                        Icon = Images.Icons_26px.Close
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "No Invites",
                                        TextSize = 32,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        LayoutOrder = 10
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "You haven't been invited to any guild yet!",
                                        TextSize = 22,
                                        TextTransparency = 0.5,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        TextWrapped = true,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 20
                                    })
                                }
                            })
                        end
                    end)
                },

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),

            Footer = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 40,

                [Children] = {
                    Send = scope:PrimaryButton({
                        Size = UDim2.fromOffset(240, 56),
                        Text = "Back",
                        TextSize = 22,
                        Color = Colors.Gray,

                        [OnEvent("Activated")] = function()
                            selectedPage:set("Home")
                        end
                    })
                }
            })
        }
    }))
end
