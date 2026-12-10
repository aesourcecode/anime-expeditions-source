local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local LeaderboardProcessor = require(Package.Components.Processors.Leaderboard)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ListHeader = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.Header),
    LeaderboardEntry = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.Entry),
    LeaderboardPersonalEntry = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.PersonalEntry),
    LeaderboardProcessor = require(Package.Components.Processors.Leaderboard)
}

export type Properties = ThemedBlock.Properties & LeaderboardProcessor.State & {
    LeaderboardStates: LeaderboardProcessor.State?,
    UIScale: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Theme = "Color",
    BackgroundTransparency = 0.25,
    BackgroundColor3 = Colors.DarkerGray,
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local leaderboardStates: LeaderboardProcessor.State = props.LeaderboardStates or scope:LeaderboardProcessor(props)
    local isEmpty = scope:IsEqual(leaderboardStates.EntryCount, 0)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:ListHeader({
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,
                CornerRadius = props.CornerRadius
            }),

            scope:StyledVirtualScroller({
                Size = UDim2.fromScale(1, 1),
                ScrollBarThickness = props.ScrollBarThickness,
                LayoutOrder = 10,
                UIScale = props.UIScale,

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
                        Stat = leaderboardStates.LeaderboardName,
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
                                        Text = "Retrieving Leaderboard Data...",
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
                if use(leaderboardStates.HasRank) then
                    return scope:LeaderboardPersonalEntry({
                        Stat = leaderboardStates.LeaderboardName,
                        Key = scope:KeyOf(leaderboardStates.LocalRankData, "Key"),
                        Value = scope:KeyOf(leaderboardStates.LocalRankData, "Value"),
                        Rank = scope:KeyOf(leaderboardStates.LocalRankData, "Rank"),
                        LayoutOrder = 100,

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
