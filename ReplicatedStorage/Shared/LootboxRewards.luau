local LootboxRewards = {}

LootboxRewards.RESET_INTERVAL = 86400

function LootboxRewards.GetResetKey(timestamp: number): number
    return math.floor(timestamp / LootboxRewards.RESET_INTERVAL)
end

function LootboxRewards.GetEntryKey(index: number, entry: {}): string
    return `{index}:{entry.Asset}`
end

function LootboxRewards.GetProgress(dailyData: {}?, index: number, entry: {}, resetKey: number): number
    if not dailyData or dailyData.ResetKey ~= resetKey then
        return 0
    end

    local counts = dailyData.Counts or {}
    return counts[LootboxRewards.GetEntryKey(index, entry)] or 0
end

-- Keep the sheet order: duplicate assets must resolve to the first matching row.
function LootboxRewards.CreatePlan(rewards: {})
    local replacements = {}
    local fallbacks = {}
    local hasCaps = false

    for index, entry in rewards do
        local cap = entry.DailyCap
        if cap == nil or cap == 0 then
            continue
        end
        if type(cap) ~= "number" or not math.isfinite(cap) or cap < 0 or cap % 1 ~= 0 then
            return nil, `Invalid daily cap for reward {index} ({entry.Asset})`
        end

        hasCaps = true
        if type(entry.DailyCapReplacement) ~= "string" or entry.DailyCapReplacement == "" then
            return nil, `Daily cap replacement missing for reward {index} ({entry.Asset})`
        end
        for replacementIndex, replacement in ipairs(rewards) do
            if replacement.Asset == entry.DailyCapReplacement then
                replacements[index] = replacementIndex
                break
            end
        end
        if not replacements[index] then
            -- A replacement-only asset inherits the capped row's amount by default.
            replacements[index] = 0
            fallbacks[index] = {
                Asset = entry.DailyCapReplacement,
                Amount = entry.Amount
            }
        end
    end

    -- Reject cycles before consuming a box, even if the affected caps are not full yet.
    for index in replacements do
        local visited = {}
        local currentIndex = index
        while replacements[currentIndex] do
            if visited[currentIndex] then
                return nil, `Daily cap replacement cycle at reward {currentIndex}`
            end
            visited[currentIndex] = true
            currentIndex = replacements[currentIndex]
        end
    end

    return {
        Rewards = rewards,
        Replacements = replacements,
        Fallbacks = fallbacks,
        HasCaps = hasCaps
    }
end

-- Return the effective rows and their original indexes for progress accounting.
function LootboxRewards.GetRewards(plan: {}, dailyData: {}?, resetKey: number, display: boolean?)
    local rewards = {}
    local rewardIndexes = {}

    for index, originalEntry in ipairs(plan.Rewards) do
        local rewardIndex = index
        local entry = originalEntry

        while plan.Replacements[rewardIndex] do
            local progress = LootboxRewards.GetProgress(dailyData, rewardIndex, entry, resetKey)
            if progress < entry.DailyCap then
                break
            end
            local replacementIndex = plan.Replacements[rewardIndex]
            if replacementIndex == 0 then
                entry = plan.Fallbacks[rewardIndex]
                rewardIndex = 0 -- Synthetic replacements have no configured entry cap.
                break
            end
            rewardIndex = replacementIndex
            entry = plan.Rewards[rewardIndex]
        end

        local reward = table.clone(entry)
        -- A replacement retains its own amount/data, but occupies the original chance
        -- bucket.
        reward.Chance = originalEntry.Chance
        reward.Weight = originalEntry.Weight
        if display and plan.Replacements[index] then
            reward.DailyCapDisplay = {
                Asset = originalEntry.Asset,
                Limit = originalEntry.DailyCap,
                Progress = LootboxRewards.GetProgress(dailyData, index, originalEntry, resetKey),
                Replacement = if rewardIndex ~= index then reward.Asset else nil,
                ResetAt = (resetKey + 1) * LootboxRewards.RESET_INTERVAL
            }
        end

        rewards[index] = reward
        rewardIndexes[index] = rewardIndex
    end

    return rewards, rewardIndexes
end

return LootboxRewards
