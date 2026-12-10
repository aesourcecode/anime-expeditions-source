local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionInfo = require(ReplicatedStorage.Shared.Information.Events.Summer2026Event.FusionInfo)
local FusionUtils = require(ReplicatedStorage.Shared.Information.Events.Summer2026Event.FusionUtils)

return function(context, unitName: string)
    local star2 = FusionInfo.StarStatBonuses[2]
    local star3 = FusionInfo.StarStatBonuses[3]
    return table.concat({
        `MaxStar={FusionInfo.MaxStar} RequiredDuplicates={FusionInfo.RequiredDuplicates}`,
        `Eligible={FusionUtils.IsUnitEligible(unitName)} for {unitName}`,
        `2star Damage={star2.Damage} SPAReduction={star2.SPAReduction} Range={star2.Range}`,
        `3star Damage={star3.Damage} SPAReduction={star3.SPAReduction} Range={star3.Range}`
    }, "\n")
end
