local LevelMilestones = {}

LevelMilestones.MaxMilestoneCount = 50
LevelMilestones.MilestoneEvery = 5

LevelMilestones.GemIncreasePerLevel = 120
LevelMilestones.GoldIncreasePerLevel = 180

LevelMilestones.TraitRerollIncreasePerLevel = 2
LevelMilestones.TraitRerollIncreaseEvery = 20

LevelMilestones.StartingRewards = {
    { Asset = "Gem", Amount = 350 },
    { Asset = "Gold", Amount = 650 },
    { Asset = "TraitReroll", Amount = 4 }
}

function LevelMilestones:GetRewardsForLevel(level: number)
    assert(
        typeof(level) == "number" and level % LevelMilestones.MilestoneEvery == 0 and level > 0,
        `Level needs to be a number or divisible by {LevelMilestones.MilestoneEvery}!`
    )
    assert(
        level / LevelMilestones.MilestoneEvery <= LevelMilestones.MaxMilestoneCount,
        `Level can't exceed maximum milestone count!`
    )

    local levelOffset = math.floor(level / LevelMilestones.MilestoneEvery) - 1

    local gems = LevelMilestones.StartingRewards[1].Amount + LevelMilestones.GemIncreasePerLevel * levelOffset
    local gold = LevelMilestones.StartingRewards[2].Amount + LevelMilestones.GoldIncreasePerLevel * levelOffset
    local traitRerolls = LevelMilestones.StartingRewards[3].Amount
    if level % LevelMilestones.TraitRerollIncreaseEvery == 0 then
        traitRerolls += LevelMilestones.TraitRerollIncreasePerLevel * math.floor(
            level / LevelMilestones.TraitRerollIncreaseEvery
        )
    end

    return {
        { Asset = "Gem", Amount = gems },
        { Asset = "Gold", Amount = gold },
        { Asset = "TraitReroll", Amount = traitRerolls }
    }
end

return LevelMilestones
