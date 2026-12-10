local CollectionService = game:GetService("CollectionService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    LeaderboardDisplay = require(Package.Components.Menu.LeaderboardDisplay)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local leaderboardDisplays = CollectionService:GetTagged("LeaderboardDisplay")
    peek(Dependencies.PlayerData).TournamentData = {
        ActiveBrackets = {
            Solo = {
                ["1"] = {
                    BracketName = "1234",
                    HighestScore = 100
                }
            },
            Duo = {
                ["1"] = {
                    BracketName = "1234",
                    HighestScore = 100
                }
            },
            Infinite_1 = {
                ["1"] = {
                    BracketName = "1234",
                    HighestScore = 100
                }
            }
        },
        ClearHistory = {
            Daily = math.floor(os.time() / (24 * 60 * 60))
        }
    }
    Dependencies.SessionData = {
        TournamentTeamInvites = {}
    }
    for i = 1, 10 do
        Dependencies.SessionData.TournamentTeamInvites[i] = math.random(1000000000)
    end

    scope:BindAction("GetTournamentLeaderboardData", function(tournamentId: string)
        if tournamentId == "Duo" then
            return
        end

        local output = {}

        for index = 1, 100 do
            table.insert(output, {
                key = `{math.random(1000000000)},{math.random(1000000000)}`,
                value = math.random(1, 1000000000)
            })
        end
        return output
    end)

    scope:New "Frame" {
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:ForPairs(leaderboardDisplays, function(use, scope: typeof(scope), index: number, display: BasePart)
                return index,
                    scope:LeaderboardDisplay({
                        LeaderboardType = scope:AttributeOf(display, "LeaderboardType"),
                        Adornee = display,
                        Parent = target
                    })
            end)
        }
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
