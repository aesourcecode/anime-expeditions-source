local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ListHeader = require(Package.Components.Menu.Tournament.Leaderboard.Header),
    LeaderboardEntry = require(Package.Components.Menu.Tournament.Leaderboard.Entry),
    LeaderboardPersonalEntry = require(Package.Components.Menu.Tournament.Leaderboard.PersonalEntry),
    TournamentLeaderboardProcessor = require(Package.Components.Processors.Tournament.Leaderboard),
    TournamentPlacementProcessor = require(Package.Components.Processors.Tournament.Placement)
}

type Properties = ThemedBlock.Properties & {
    TournamentStates: TournamentProcessor.State,
    BracketName: Fusion.UsedAs<string>?,
    UIScale: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 4),

    Theme = "Color",
    BackgroundTransparency = 0.25,
    BackgroundColor3 = Colors.DarkerGray,
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local tournamentStates = props.TournamentStates

    -- States
    local bracket = scope:Fallback(props.BracketName, tournamentStates.Bracket)
    local leaderboardStates = scope:TournamentLeaderboardProcessor({
        TournamentStates = tournamentStates,
        Season = tournamentStates.Season,
        Bracket = bracket
    })
    local isEmpty = scope:IsEqual(leaderboardStates.EntryCount, 0)
    local isBracketAssigned = scope:IsValid(bracket)

    return scope:Block(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            scope:ListHeader({
                Theme = props.Theme,
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,
                CornerRadius = props.CornerRadius
            }),

            scope:StyledVirtualScroller({
                Size = UDim2.fromScale(1, 1),
                ScrollBarImageColor3 = scope:TKeyOf(props.Gradient, { "Keypoints", 1, "Value" }, Colors.White),
                ScrollBarThickness = props.ScrollBarThickness,
                UIScale = props.UIScale,
                LayoutOrder = 10,

                ItemCount = leaderboardStates.EntryCount,
                ItemHeight = 28,
                ItemPadding = 4,
                PaddingLeft = UDim.new(),
                PaddingRight = UDim.new(0, 4),
                PaddingTop = UDim.new(),
                PaddingBottom = UDim.new(),
                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local entryData = scope:KeyOf(leaderboardStates.LeaderboardData, index)

                    return scope:LeaderboardEntry({
                        Key = scope:KeyOf(entryData, "Key"),
                        Value = scope:KeyOf(entryData, "Value"),
                        Rank = scope:KeyOf(entryData, "Rank"),

                        Theme = props.Theme,
                        BackgroundColor3 = props.BackgroundColor3,
                        BackgroundTransparency = props.BackgroundTransparency,
                        CornerRadius = props.CornerRadius
                    })
                end,

                Overlay = {
                    Empty = scope:Computed(function(use, scope: typeof(scope))
                        if use(isEmpty) then
                            return scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                Theme = props.Theme,
                                BackgroundColor3 = props.BackgroundColor3,
                                BackgroundTransparency = props.BackgroundTransparency,
                                CornerRadius = props.CornerRadius,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = UDim.new(0, 32)
                                    },
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Switch(isBracketAssigned)({
                                            [false] = "Your bracket has not been assigned yet...",
                                            [true] = "Retrieving Leaderboard Data..."
                                        }),
                                        TextSize = 18,
                                        TextTransparency = 0.5,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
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
            scope:Computed(function(use, scope: typeof(scope))
                if use(tournamentStates.HasScore) or use(leaderboardStates.HasRank) then
                    local placement = scope:TournamentPlacementProcessor(tournamentStates)

                    return scope:LeaderboardPersonalEntry({
                        Key = tournamentStates.TeamKey,
                        Value = scope:Fallback(
                            scope:KeyOf(leaderboardStates.LocalRankData, "Value"),
                            tournamentStates.HighestScore
                        ),
                        Rank = scope:Fallback(scope:KeyOf(leaderboardStates.LocalRankData, "Rank"), placement),
                        TournamentId = scope:Fallback(tournamentStates.ID, "Solo"),
                        LayoutOrder = 20,

                        Theme = props.Theme,
                        BackgroundColor3 = props.BackgroundColor3,
                        BackgroundTransparency = props.BackgroundTransparency,
                        CornerRadius = props.CornerRadius
                    })
                end
            end)
        }
    }))
end
