local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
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
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    PlayerLabel = require(Package.Components.Labels.PlayerLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    InvitePlayerPrompt = require(Package.Components.Prompts.InvitePlayer),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    TournamentStates: TournamentProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local tournamentStates = props.TournamentStates
    local localPlayer = Players.LocalPlayer

    local isFinalizeAllowed = scope:IsEqual(tournamentStates.PlayerLimit, scope:Length(tournamentStates.Team))
    local teamPlayers = scope:ForPairs(
        tournamentStates.Team,
        function(use, scope: typeof(scope), index: number, userId: number)
            return index, Players:GetPlayerByUserId(userId)
        end
    )

    -- Functions
    local function promptInvitePlayer()
        scope:InvitePlayerPrompt({
            Title = "Invite Players",
            Blacklist = teamPlayers,
            Gradient = tournamentStates.Gradient,
            StackOrder = 2,

            OnInvite = function(player: Player)
                Actions.TournamentTeamInvite(peek(tournamentStates.ID), player)
            end
        })
    end
    local function kickPlayer(userId: number)
        local player = Players:GetPlayerByUserId(userId)
        if player then
            Actions.TournamentTeamKick(peek(tournamentStates.ID), player)
        end
    end
    local function finalizeTeam()
        Actions.TournamentFinalizeTeam(peek(tournamentStates.ID))
    end
    local function promptForfeitTeam()
        scope:ConfirmationPrompt({
            Title = "Leave Team",
            Text = "Are you sure you would like to forfeit your team's score?",
            SubText = "(You may only forfeit a team's score once per season)",
            DeclineText = "Forfeit Score",
            CancelText = "Cancel",
            DelayTime = 3,
            StackOrder = 2,

            OnDecline = function()
                Actions.TournamentTeamForfeit(peek(tournamentStates.ID))
            end,
            OnCancel = function() end
        })
    end

    scope:PromptMenu({
        Size = UDim2.fromOffset(720, 0),
        Title = scope:Output(string.format, "%s Team", tournamentStates.ID),
        Gradient = tournamentStates.Gradient,
        Padding = UDim.new(0, 12),

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12)
            },
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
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
                    HeaderLabels = scope:Computed(function(use, scope: typeof(scope))
                        if use(tournamentStates.HasScore) then
                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        { "HighestScore", "Bracket" },
                                        function(use, scope: typeof(scope), index: number, stat: string)
                                            return index,
                                                scope:StatLabel({
                                                    TournamentStates = tournamentStates,
                                                    Stat = stat,
                                                    LayoutOrder = index
                                                })
                                        end
                                    )
                                }
                            })
                        end
                    end),
                    PlayerLabels = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:ForPairs(
                                tournamentStates.TeamStableKeys,
                                function(use, scope: typeof(scope), index: number)
                                    local userId = scope:KeyOf(tournamentStates.Team, index)
                                    local isEmpty = scope:Not(scope:IsValid(userId))
                                    local isTeamEditable = scope:Not(tournamentStates.IsTeamFinalized)
                                    local isPlayerEditable = scope:IsNotEqual(userId, localPlayer.UserId)
                                    local canInvite = scope:And(
                                        tournamentStates.IsTeamLeader,
                                        isPlayerEditable,
                                        isTeamEditable,
                                        isEmpty
                                    )
                                    local canKick = scope:And(
                                        tournamentStates.IsTeamLeader,
                                        isPlayerEditable,
                                        isTeamEditable,
                                        scope:Not(isEmpty)
                                    )

                                    return index,
                                        scope:PlayerLabel({
                                            UserId = userId,
                                            LayoutOrder = index,

                                            OnInvite = scope:Switch(canInvite)({
                                                [true] = promptInvitePlayer
                                            }),
                                            OnKick = scope:Switch(canKick)({
                                                [true] = function()
                                                    kickPlayer(peek(userId))
                                                end
                                            })
                                        })
                                end
                            )
                        }
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    FinalizeTeam = scope:Computed(function(use, innerScope: typeof(scope))
                        if not use(tournamentStates.HasTeam) then
                            return innerScope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 64),
                                Text = "Finalize Team",
                                Color = Colors.Green,
                                Disabled = innerScope:Not(
                                    innerScope:And(isFinalizeAllowed, tournamentStates.IsTeamLeader)
                                ),
                                TextSize = 22,

                                [Keys.Tooltip] = innerScope:Switch(isFinalizeAllowed)({
                                    [false] = "All team slots must be filled!"
                                }),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    finalizeTeam()
                                end
                            })
                        end
                    end),
                    LeaveTeam = scope:Computed(function(use, innerScope: typeof(scope))
                        if use(tournamentStates.HasTeam) and use(tournamentStates.IsTeamFinalized) then
                            return innerScope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 64),
                                Text = "Leave Team",
                                Color = Colors.Red,
                                TextSize = 22,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = function()
                                    promptForfeitTeam()
                                end
                            })
                        end
                    end)
                }
            })
        }
    })
    return scope
end
