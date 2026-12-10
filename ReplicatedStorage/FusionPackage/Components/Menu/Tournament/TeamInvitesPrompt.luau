local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    PlayerLabel = require(Package.Components.Labels.PlayerLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    TournamentStates: TournamentProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local tournamentStates = props.TournamentStates

    -- States
    local canScroll = scope:Value(false)
    local invites = scope:KeyOf(Dependencies.SessionData, "TournamentTeamInvites")
    local inviteCount = scope:Length(invites)
    local isEmpty = scope:IsEqual(inviteCount, 0)
    local tournamentId = peek(tournamentStates.ID)

    local inviteUserIds = scope:Computed(function(use, scope: typeof(scope))
        local dict = use(invites) or {}
        local result = {}

        for inviterId, inviteData in dict do
            if inviteData.TournamentId == tournamentId then
                table.insert(result, tonumber(inviterId))
            end
        end

        return result
    end)

    local inviteCount = scope:Length(inviteUserIds)
    local isEmpty = scope:IsEqual(inviteCount, 0)

    -- Functions
    local function acceptInvite(userId: number)
        Actions.TournamentTeamAcceptInvite(tournamentId, userId)
    end

    scope:PromptMenu({
        Size = UDim2.fromOffset(800, 0),
        Title = scope:Output(string.format, "%s Team Invites", tournamentStates.ID),
        Gradient = tournamentStates.Gradient,
        Padding = UDim.new(0, 12),

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Warning = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Choose your teammates wisely! You will not be able to join "
                    .. "another team without forfeiting your current team’s score!\n"
                    .. Utils.transparency("(You may only forfeit a team’s score once per season)", 0.5),
                TextSize = 20,
                TextTransparency = 0.25,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            }),
            PlayerLabels = scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 360),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 20,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:VirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        ScrollBarImageColor3 = scope:KeyOf(tournamentStates.Gradient, "Keypoints", 1, "Value"),
                        ScrollBarThickness = 8,
                        CanScroll = canScroll,
                        ItemHeight = 96,
                        ItemPadding = 4,
                        ItemCount = inviteCount,

                        RenderItem = function(scope: typeof(scope), index: number)
                            local userId = scope:KeyOf(inviteUserIds, index)
                            local resolvedUserId = peek(userId)

                            return scope:PlayerLabel({
                                UserId = userId,
                                LayoutOrder = index,

                                OnAccept = function()
                                    acceptInvite(resolvedUserId)
                                end
                            })
                        end,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingRight = scope:Spring(
                                    scope:Switch(canScroll)({
                                        [false] = UDim.new(),
                                        [true] = UDim.new(0, 12)
                                    }),
                                    25
                                )
                            },
                            Empty = scope:Computed(function(use, scope: typeof(scope))
                                if use(isEmpty) then
                                    return scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "No Invites",
                                                TextSize = 20,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                            })
                                        },
                                        Styling = {
                                            scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.DarkerGray,

                                                [Children] = scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                }
                                            }
                                        }
                                    })
                                end
                            end)
                        }
                    })
                },
                Overlay = {
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.DarkGray,
                        Transparency = 0.5,
                        CornerRadius = UDim.new(0, 8)
                    })
                }
            })
        }
    })
    return scope
end
