local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Container = require(Package.Components.Base.Container),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GameModifierIcon = require(Package.Components.Icons.GameModifier),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    TeamPlayerIcon = require(Package.Components.Menu.Tournament.TeamPlayerIcon),
    ScoreTypeInfo = require(Package.Components.Menu.Tournament.ScoreTypeInfo),
    TournamentLeaderboard = require(Package.Components.Menu.Tournament.Leaderboard),
    StatLabel = require(Package.Components.Menu.Tournament.StatLabel),
    EditTeamPrompt = require(Package.Components.Menu.Tournament.EditTeamPrompt),
    TeamInvitesPrompt = require(Package.Components.Menu.Tournament.TeamInvitesPrompt)
}

type Properties = {
    TournamentStates: TournamentProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local tournamentStates = props.TournamentStates

    -- States
    local selectedId = scope:GetState("Tournament_SelectedId")
    local selectedPage = scope:GetState("Tournament_SelectedPage")
    local isMissingTeam = scope:And(tournamentStates.RequiresTeam, scope:Not(tournamentStates.HasTeam))

    Actions.TournamentRequestEnter()

    local orderedModifiers = scope:Computed(function(use, scope: typeof(scope))
        local modifiers = use(tournamentStates.Modifiers) or {}
        local output = {}

        for modifierName in modifiers do
            table.insert(output, modifierName)
        end
        table.sort(output)
        return output
    end)

    -- Styling
    local gradient = tournamentStates.Gradient

    -- Functions
    local function promptEditTeam()
        scope:EditTeamPrompt({
            TournamentStates = tournamentStates
        })
    end
    local function promptTeamInvites()
        scope:TeamInvitesPrompt({
            TournamentStates = tournamentStates
        })
    end

    return {
        HeaderLabels = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8),
            LayoutOrder = 10,

            [Children] = {
                scope:ForPairs(
                    { "DisplayTimeLeft", "HighestScore", "BracketDisplay" },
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
        }),
        Content = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 24),
            LayoutOrder = 20,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Left = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 18),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Team = scope:Computed(function(use, scope: typeof(scope))
                            if use(tournamentStates.TeamsEnabled) then
                                return scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Padding = UDim.new(0, 2),

                                    [Children] = {
                                        Title = scope:GlowTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Tournament Team",
                                            TextSize = 20,
                                            TextGradient = gradient,
                                            GradientRotation = 90,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        }),
                                        Description = scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Output(
                                                string.format,
                                                "This tournament requires %i players to participate!",
                                                tournamentStates.PlayerLimit
                                            ),
                                            TextSize = 18,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            LayoutOrder = 10
                                        }),
                                        Content = scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 12),
                                            LayoutOrder = 20,

                                            [Children] = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 10)
                                                },
                                                scope:Block({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    Padding = UDim.new(0, 8),
                                                    LayoutOrder = 20,

                                                    [Children] = {
                                                        scope:ForPairs(tournamentStates.TeamStableKeys, function(
                                                            use,
                                                            scope: typeof(scope),
                                                            index: number
                                                        )
                                                            return index,
                                                                scope:TeamPlayerIcon({
                                                                    TournamentStates = tournamentStates,
                                                                    Index = index,
                                                                    LayoutOrder = index
                                                                })
                                                        end)
                                                    }
                                                }),
                                                scope:PrimaryButton({
                                                    Size = UDim2.fromOffset(180, 64),
                                                    Gradient = scope:Switch(isMissingTeam)({
                                                        [true] = Colors.Gradients.Green
                                                    }),
                                                    Color = scope:Switch(isMissingTeam)({
                                                        [false] = Colors.Gray
                                                    }),
                                                    Text = "Your Team",
                                                    TextSize = 22,
                                                    LayoutOrder = 100,

                                                    [OnEvent("Activated")] = promptEditTeam,

                                                    [Children] = {
                                                        scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    }
                                                })
                                            }
                                        })
                                    }
                                })
                            end
                        end),
                        Scoring = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 6),
                            LayoutOrder = 10,

                            [Children] = {
                                Title = scope:GlowTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Scoring Condition",
                                    TextSize = 20,
                                    TextGradient = gradient,
                                    GradientRotation = 90,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                }),
                                scope:ScoreTypeInfo({
                                    Size = UDim2.fromScale(1, 0),
                                    ScoreType = tournamentStates.ScoreType,
                                    Gradient = gradient,
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Modifiers = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 24),
                            LayoutOrder = 20,

                            [Children] = {
                                GameModifiers = scope:Container({
                                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                        return scope:Block({
                                            Padding = UDim.new(0, 4),
                                            [Children] = {
                                                Title = scope:GlowTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = "Game Modifiers",
                                                    TextSize = 20,
                                                    TextGradient = gradient,
                                                    GradientRotation = 90,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                }),
                                                Icons = scope:Block({
                                                    FillDirection = Enum.FillDirection.Horizontal,

                                                    [Children] = content
                                                })
                                            }
                                        })
                                    end,
                                    Content = scope:ForPairs(
                                        scope:StableKeys(orderedModifiers),
                                        function(use, scope: typeof(scope), index: number)
                                            local modifier = scope:KeyOf(orderedModifiers, index)
                                            local value = scope:KeyOf(tournamentStates.Modifiers, modifier)

                                            return index,
                                                scope:GameModifierIcon({
                                                    Size = UDim2.fromOffset(56, 56),
                                                    Modifier = modifier,
                                                    Value = value,
                                                    HasTooltip = true,
                                                    LayoutOrder = index
                                                })
                                        end
                                    )
                                }),
                                EnemyResistances = scope:Container({
                                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                        return scope:Block({
                                            Padding = UDim.new(0, 4),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                Title = scope:GlowTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = "Enemy Resistances",
                                                    TextSize = 20,
                                                    TextGradient = gradient,
                                                    GradientRotation = 90,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                }),
                                                Icons = scope:Block({
                                                    FillDirection = Enum.FillDirection.Horizontal,

                                                    [Children] = content
                                                })
                                            }
                                        })
                                    end,
                                    Content = scope:ForPairs(
                                        scope:StableKeys(tournamentStates.EnemyResistances),
                                        function(use, scope: typeof(scope), resistanceType: string)
                                            local resistanceAmount =
                                                scope:KeyOf(tournamentStates.EnemyResistances, resistanceType)

                                            return resistanceType,
                                                scope:EnemyResistanceIcon({
                                                    Size = UDim2.fromOffset(56, 56),
                                                    ResistanceType = resistanceType,
                                                    ResistanceAmount = resistanceAmount,
                                                    HasTooltip = true,
                                                    LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                                        local value = use(resistanceAmount) or 100
                                                        return -value
                                                    end)
                                                })
                                        end
                                    )
                                })
                            }
                        })
                    }
                }),
                Right = scope:Block({
                    Size = UDim2.new(0, 400, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 6),
                    LayoutOrder = 10,

                    [Children] = {
                        Title = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Bracket Leaderboard",
                            TextSize = 20,
                            TextGradient = gradient,
                            GradientRotation = 90,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
                        scope:TournamentLeaderboard({
                            Size = UDim2.fromScale(1, 1),
                            TournamentStates = tournamentStates,
                            Gradient = tournamentStates.Gradient,
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }
                        })
                    }
                })
            }
        }),
        Actions = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 12),
            LayoutOrder = 100,

            [Children] = {
                Select = scope:PrimaryButton({
                    Size = UDim2.fromOffset(0, 72),
                    Text = scope:Switch(isMissingTeam)({
                        [true] = "Team Required",
                        [false] = "Enter Tournament"
                    }),
                    TextSize = 24,
                    Gradient = Colors.Gradients.Green,
                    Disabled = isMissingTeam,

                    [OnEvent("Activated")] = function()
                        Actions.SetQueueData({
                            Gamemode = peek(tournamentStates.Gamemode),
                            MapName = peek(tournamentStates.MapName),
                            ActName = peek(tournamentStates.ActName),
                            Difficulty = peek(tournamentStates.Difficulty),
                            TournamentId = peek(selectedId),
                            MaxPlayers = peek(tournamentStates.PlayerLimit)
                        })
                    end
                }),
                Invites = scope:Computed(function(use, scope: typeof(scope))
                    if use(tournamentStates.TeamsEnabled) and not use(tournamentStates.HasTeam) then
                        return scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 72),
                            Text = "Team Invites",
                            TextSize = 24,
                            Color = Colors.Gray,
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = promptTeamInvites
                        })
                    end
                end),
                Rewards = scope:PrimaryButton({
                    Size = UDim2.fromOffset(0, 72),
                    Text = "Leaderboard Rewards",
                    TextSize = 24,
                    Color = Colors.Gray,
                    LayoutOrder = 20,

                    [OnEvent("Activated")] = function()
                        selectedPage:set("Rewards")
                    end
                })
            }
        })
    }
end
