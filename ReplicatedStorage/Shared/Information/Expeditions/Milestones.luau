local Milestones = {}

Milestones.MilestoneMaxLevel = 10
Milestones.MilestoneMaxExp = 10
Milestones.QuestMilestoneReward = 30
Milestones.GamemodeMilestoneReward = 1
Milestones.ResetInterval = 7 * 24 * 60 * 60
Milestones.ResetIndex = 2 -- Increment to force reset milestone + quest data
Milestones.QuestCategory = "Expedition_Weekly"

Milestones.Rewards = {
    [1] = {
        { Asset = "Gem", Amount = 1_000 }
    },
    [2] = {
        { Asset = "EquipmentLock", Amount = 10 }
    },
    [3] = {
        { Asset = "Gold", Amount = 10_000 }
    },
    [4] = {
        { Asset = "EquipmentReroll", Amount = 10 }
    },
    [5] = {
        { Asset = "Gem", Amount = 1_500 }
    },
    [6] = {
        { Asset = "EquipmentLock", Amount = 15 }
    },
    [7] = {
        { Asset = "Gold", Amount = 15_000 }
    },
    [8] = {
        { Asset = "EquipmentReroll", Amount = 15 }
    },
    [9] = {
        { Asset = "Gem", Amount = 2000 }
    },
    [10] = {
        { Asset = "TraitReroll", Amount = 25 }
    }
}

function Milestones:GetResetKey(now: number?)
    local now: number = now or os.time()
    local resetKey = now - (now % Milestones.ResetInterval)
    local resetKeyOffset = Milestones.ResetIndex * 100000000
    return resetKey + resetKeyOffset
end

function Milestones:GetQuestRerollCost(): number
    return 5_000
end

return Milestones
