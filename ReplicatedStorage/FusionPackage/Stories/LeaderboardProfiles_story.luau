local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    LeaderboardEntry = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.Entry),
    TournamentEntry = require(Package.Components.Menu.Tournament.Leaderboard.Entry)
}

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else scoped(Fusion, State, Components)

    -- Fixture state stays separate from profile and leaderboard data.
    local selectedProfile = scope:Value("Click a player name to preview the profile request.")
    local teamKey = "3624840983,1148018991,1"
    local recycledKey = scope:Value(teamKey)

    -- Functions
    local function viewProfile(username: string)
        selectedProfile:set(`Open Profile: @{username}`)
    end

    local function recycleEntry()
        recycledKey:set(if peek(recycledKey) == teamKey then "3624840983" else teamKey)
    end

    scope:Block({
        Name = "LeaderboardProfilesPreview",
        Size = UDim2.new(1, -32, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0, 16, 0, 16),
        Padding = UDim.new(0, 12),
        Parent = target,

        [Children] = {
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Top Total Playtime",
                TextSize = 28
            }),
            scope:LeaderboardEntry({
                Name = "SoloEntry",
                Key = "3624840983",
                Stat = "TotalPlaytime",
                Value = 1234567,
                Rank = 1,
                Theme = "DarkGray",
                OnViewProfile = viewProfile,
                LayoutOrder = 10
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Team Leaderboard",
                TextSize = 22,
                LayoutOrder = 20
            }),
            scope:TournamentEntry({
                Name = "TeamEntry",
                Key = teamKey,
                Value = 987654,
                Rank = 2,
                Theme = "DarkGray",
                OnViewProfile = viewProfile,
                LayoutOrder = 30
            }),
            scope:TournamentEntry({
                Name = "RecycledEntry",
                Key = recycledKey,
                Value = 12345,
                Rank = 3,
                Theme = "DarkGray",
                OnViewProfile = viewProfile,
                LayoutOrder = 40
            }),
            scope:LeaderboardEntry({
                Name = "UnavailableEntry",
                Key = "",
                Stat = "TotalPlaytime",
                Value = 0,
                Rank = 0,
                Theme = "DarkGray",
                OnViewProfile = viewProfile,
                LayoutOrder = 50
            }),
            scope:PrimaryButton({
                Size = UDim2.new(1, 0, 0, 44),
                Text = "Switch Third Row Between Team and Solo",
                TextSize = 18,
                Color = Colors.Gray,
                LayoutOrder = 60,

                [OnEvent("Activated")] = recycleEntry
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = selectedProfile,
                TextSize = 18,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 70
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
