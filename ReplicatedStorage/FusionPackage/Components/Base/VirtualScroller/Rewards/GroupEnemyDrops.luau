local Package = script:FindFirstAncestor("FusionPackage")
local Types = require(Package.Types)

export type DisplayEntry = {
    Reward: Types.RewardEntry,
    SourceIndex: number,
    GroupAsset: string?,
    GroupSize: number?,
    Expanded: boolean?
}

return function(rewards: { Types.RewardEntry }, expanded: { [string]: boolean }, enabled: boolean): { DisplayEntry }
    local groups = {}
    if enabled then
        for index, reward in rewards do
            if reward.EnemyName == nil then
                continue
            end

            local group = groups[reward.Asset]
            if not group then
                group = {}
                groups[reward.Asset] = group
            end
            table.insert(group, {
                Reward = reward,
                SourceIndex = index
            })
        end
    end

    local output = {}
    local displayed = {}
    for index, reward in rewards do
        local group = reward.EnemyName ~= nil and groups[reward.Asset]
        if not group or #group < 2 then
            table.insert(output, {
                Reward = reward,
                SourceIndex = index
            })
            continue
        end
        if displayed[reward.Asset] then
            continue
        end
        displayed[reward.Asset] = true

        local isExpanded = expanded[reward.Asset] == true
        table.insert(output, {
            -- A group has no shared amount, chance, or pity progress.
            Reward = {
                Asset = reward.Asset,
                EnemyName = reward.EnemyName,
                Data = reward.Data
            },
            SourceIndex = index,
            GroupAsset = reward.Asset,
            GroupSize = #group,
            Expanded = isExpanded
        })
        if isExpanded then
            for _, entry in group do
                table.insert(output, entry)
            end
        end
    end
    return output
end
