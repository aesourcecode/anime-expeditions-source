local ServerScriptService = game:GetService("ServerScriptService")

local TestRunner = require(script.Parent.TestRunner)

local RewardPoolTest = {}

function RewardPoolTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local TournamentClass = TestRunner.RequireOrSkip("RewardPool", function()
        return require(Root.TournamentClass)
    end)

    if not TournamentClass then
        return
    end

    local soloRewards = TestRunner.RequireOrSkip("RewardPool", function()
        return require(Root.Tournaments.Solo.Parameters.Rewards.S1).Rewards
    end)

    if soloRewards then
        TestRunner.Suite("RewardPool.Solo (S1)", function(suite)
            suite.Test("rank 1 claims the Top rank-1 tier only, not Percentile too", function()
                local pool = TournamentClass.GetRewardPool(soloRewards, nil, 1, 100, nil)
                TestRunner.AssertEqual(
                    #pool,
                    #soloRewards.Top[1].Rewards,
                    "rank 1 should grant exactly the Top[1] reward list"
                )
            end)

            suite.Test("rank 3 falls through to the Top rank-5 tier", function()
                local pool = TournamentClass.GetRewardPool(soloRewards, nil, 3, 60, nil)
                TestRunner.AssertEqual(
                    #pool,
                    #soloRewards.Top[2].Rewards,
                    "rank 3 should grant exactly the Top[2] (Rank<=5) reward list"
                )
            end)

            suite.Test("rank beyond every Top tier falls back to Percentile", function()
                local pool = TournamentClass.GetRewardPool(soloRewards, nil, 6, 85, nil)
                local expectedTier
                for _, tier in soloRewards.Percentile do
                    if 85 >= tier.MinPercent and 85 <= tier.MaxPercent then
                        expectedTier = tier
                        break
                    end
                end
                TestRunner.AssertTrue(expectedTier ~= nil, "test setup: 85th percentile must match a tier")
                TestRunner.AssertEqual(
                    #pool,
                    #expectedTier.Rewards,
                    "rank 6 (below every Top tier) should fall back to the matching Percentile tier"
                )
            end)

            suite.Test("no rank, percentile only, picks the matching bracket", function()
                local pool = TournamentClass.GetRewardPool(soloRewards, nil, nil, 97, nil)
                TestRunner.AssertEqual(
                    #pool,
                    #soloRewards.Percentile[1].Rewards,
                    "97th percentile should hit the top Percentile tier (95-100)"
                )
            end)

            suite.Test("no rank, no percentile, no highestScore yields an empty pool", function()
                local pool = TournamentClass.GetRewardPool(soloRewards, nil, nil, nil, nil)
                TestRunner.AssertEqual(#pool, 0, "nothing should be granted with no qualifying inputs")
            end)
        end)
    end

    local smokeConfigs = {
        { name = "Duo", path = Root.Tournaments.Duo.Parameters.Rewards.S1 },
        { name = "Infinite", path = Root.Tournaments.Infinite.Parameters.Rewards.S1 },
        { name = "Release", path = Root.Tournaments.Release.Parameters.Rewards.S1 },
        { name = "TowerOfGod", path = Root.Tournaments.TowerOfGod.Parameters.Rewards.S1 }
    }

    for _, config in smokeConfigs do
        TestRunner.Suite(`RewardPool.{config.name} (S1) smoke test`, function(suite)
            suite.Test("GetRewardPool does not error across the full input matrix and never returns nil", function()
                local rewards = require(config.path).Rewards

                for _, rank in { nil, 1, 5, 999 } do
                    for _, percentile in { nil, 0, 50, 100 } do
                        for _, highestScore in { nil, 0, 999999999 } do
                            local pool = TournamentClass.GetRewardPool(rewards, rank, rank, percentile, highestScore)
                            TestRunner.AssertTrue(typeof(pool) == "table", "GetRewardPool must always return a table")
                        end
                    end
                end
            end)
        end)
    end
end

return RewardPoolTest
