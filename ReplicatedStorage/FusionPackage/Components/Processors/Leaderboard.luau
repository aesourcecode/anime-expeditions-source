local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    LeaderboardName: Fusion.UsedAs<string>,
    CombineSameScoreRanks: Fusion.UsedAs<boolean>?,
    LocalKey: Fusion.UsedAs<string>?,
    DisplayCount: Fusion.UsedAs<number>?,
    FetchLeaderboard: ((...any) -> ...any)?,
    [any]: any
}
local DefaultProperties: Properties = {
    DisplayCount = 10,
    LocalKey = Players.LocalPlayer.UserId
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local configInfo = scope:KeyOf(Dependencies.Information.Leaderboards.Configs, props.LeaderboardName)
    local displayName = scope:KeyOf(configInfo, "DisplayName")
    local displayType = scope:KeyOf(configInfo, "DisplayType")

    local fetchLeaderboard = props.FetchLeaderboard
        or function(use, scope: typeof(scope), token)
            local leaderboardName = use(props.LeaderboardName)
            local displayCount = use(props.DisplayCount)
            if not leaderboardName then
                return
            end

            local result = Actions.GetLeaderboardData(leaderboardName, displayCount)
            if not token.cancelled then
                return result
            end
        end
    local leaderboardData = scope:ComputedAsync(nil, fetchLeaderboard)
    local formattedData = scope:Computed(function(use, scope: typeof(scope))
        local combineRanks = use(props.CombineSameScoreRanks)
        local leaderboardData = use(leaderboardData) or {}
        local output = {}

        for index, data in leaderboardData do
            local rank = index

            if combineRanks then
                rank = 1

                for _, other in leaderboardData do
                    if other.value > data.value then
                        rank += 1
                    end
                end
            end

            output[index] = {
                Key = data.key,
                Value = data.value,
                Rank = rank
            }
        end
        return output
    end)
    local entryCount = scope:Length(formattedData)
    local stableKeys = scope:Computed(function(use, scope: typeof(scope))
        local displayCount = use(props.DisplayCount)
        return table.create(displayCount, true)
    end)

    -- Local Rank
    local localRankData = scope:Computed(function(use, scope: typeof(scope))
        local formattedData = use(formattedData)
        local localKey = use(props.LocalKey)

        local playerData
        for _, data in formattedData do
            if data.Key == localKey then
                playerData = data
                break
            end
        end
        return playerData
    end)
    local localRank = scope:KeyOf(localRankData, "Rank")
    local hasRank = scope:IsValid(localRankData)

    return {
        LeaderboardName = props.LeaderboardName,
        LocalKey = props.LocalKey,
        DisplayCount = props.DisplayCount,

        DisplayName = displayName,
        DisplayType = displayType,
        LeaderboardData = formattedData :: Fusion.Computed<{
            [number]: {
                Key: number,
                Value: number,
                Rank: number
            }
        }>,
        LocalRankData = localRankData,
        LocalRank = localRank,
        HasRank = hasRank,
        StableKeys = stableKeys,
        EntryCount = entryCount
    }
end

export type State = typeof(processor())
return processor
