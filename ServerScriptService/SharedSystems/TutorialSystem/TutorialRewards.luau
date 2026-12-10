local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)

-- The starter rewards that used to come with the starter unit pick. Granted once, on the
-- tutorial match win or when the tutorial is skipped, whichever comes first.
local TutorialRewards = {}

function TutorialRewards.Grant(playerClass: any, ensureUnit: boolean?): { any }?
    if playerClass:Get({ "NewPlayer" }) ~= true or playerClass:Get({ "Tutorial", "RewardsGranted" }) == true then
        return nil
    end
    playerClass:Set({ "Tutorial", "RewardsGranted" }, true)
    playerClass:Set({ "NewPlayer" }, false)

    -- A player who skips before their first summon still needs a unit to play with.
    if ensureUnit and not next(playerClass:GetHotbarData()) then
        local unitId = playerClass:AddUnit(TutorialSteps.Match.FallbackUnit)
        playerClass:EquipUnit(unitId)
    end
    local _, _, rewardEntries = playerClass:AddRewardEntries(table.clone(Information.StarterRewards), nil, false)
    return rewardEntries
end

return TutorialRewards
