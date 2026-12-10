local ServerScriptService = game:GetService("ServerScriptService")

local TestRunner = require(script.Parent.TestRunner)

local ScoringTest = {}

function ScoringTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local InfiniteTournament = TestRunner.RequireOrSkip("Scoring.Infinite", function()
        return require(Root.Tournaments.Infinite.InfiniteTournament)
    end)

    if InfiniteTournament then
        TestRunner.Suite("Scoring.Infinite", function(suite)
            suite.Test("encode/decode round-trips for a normal wave and duration", function()
                local encoded = InfiniteTournament.EncodeScore(nil, 5, 12.34)
                local wave, duration = InfiniteTournament.DecodeScore(nil, encoded)

                TestRunner.AssertEqual(wave, 5, "wave should round-trip")
                TestRunner.AssertEqual(duration, 12.34, "duration should round-trip")
            end)

            suite.Test("higher wave always outranks lower wave at realistic durations", function()
                local lowerWaveHighDuration = InfiniteTournament.EncodeScore(nil, 5, 999.99)
                local higherWaveLowDuration = InfiniteTournament.EncodeScore(nil, 6, 0)

                TestRunner.AssertTrue(
                    higherWaveLowDuration > lowerWaveHighDuration,
                    "a higher wave must always beat a lower wave regardless of duration"
                )
            end)

            suite.Test("same wave: longer final-wave duration scores higher", function()
                local shorter = InfiniteTournament.EncodeScore(nil, 5, 10)
                local longer = InfiniteTournament.EncodeScore(nil, 5, 20)

                TestRunner.AssertTrue(longer > shorter, "surviving longer on the same final wave should score higher")
            end)

            suite.Test("KNOWN LIMITATION: final-wave duration >= 10000s corrupts the encoded wave", function()
                local encoded = InfiniteTournament.EncodeScore(nil, 5, 15000)
                local decodedWave = InfiniteTournament.DecodeScore(nil, encoded)

                TestRunner.AssertTrue(
                    decodedWave ~= 5,
                    "documents that EncodeScore overflows into the wave digit once finalWaveDuration reaches ~10000s (1e6 / 100) - not fixed here since it would change the on-disk score encoding for already-saved scores, flagged for the team to decide on"
                )
            end)
        end)
    end

    local TowerOfGod = TestRunner.RequireOrSkip("Scoring.TowerOfGod", function()
        return require(Root.Tournaments.TowerOfGod)
    end)

    if TowerOfGod then
        TestRunner.Suite("Scoring.TowerOfGod", function(suite)
            suite.Test("encode/decode round-trips the floor", function()
                local achievedAt = 50_000
                local encoded = TowerOfGod.EncodeScore(nil, 7, achievedAt)
                local floor = TowerOfGod.DecodeScore(nil, encoded)

                TestRunner.AssertEqual(floor, 7, "floor should round-trip")
            end)

            suite.Test("higher floor always outranks lower floor", function()
                local lowerFloor = TowerOfGod.EncodeScore(nil, 7, 999_998)
                local higherFloor = TowerOfGod.EncodeScore(nil, 8, 0)

                TestRunner.AssertTrue(higherFloor > lowerFloor, "a higher floor must always beat a lower floor")
            end)

            suite.Test("same floor: reaching it earlier scores higher (speed tiebreak)", function()
                local earlier = TowerOfGod.EncodeScore(nil, 5, 1000)
                local later = TowerOfGod.EncodeScore(nil, 5, 2000)

                TestRunner.AssertTrue(
                    earlier > later,
                    "reaching the same floor earlier should score higher than reaching it later"
                )
            end)

            suite.Test("KNOWN CAVEAT: decoded achievedAt is achievedAt %% 999999, not the real timestamp", function()
                local realTimestamp = 1_753_000_000
                local encoded = TowerOfGod.EncodeScore(nil, 3, realTimestamp)
                local floor, decodedAchievedAt = TowerOfGod.DecodeScore(nil, encoded)

                TestRunner.AssertTrue(
                    decodedAchievedAt ~= realTimestamp,
                    "documents that DecodeScore's second return is folded into a ~11.5 day window (MAX_TIME_ENCODED), not a real timestamp - fine for tiebreak ordering, misleading if ever surfaced to players as a real date"
                )
            end)
        end)
    end
end

return ScoringTest
