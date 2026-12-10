local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(ReplicatedStorage.Shared.Utils)
local ExpeditionsInfo = Information.Expeditions

local BaseBuilding = require(script.Parent.BaseBuilding)

local ResourceBuilding = {}
ResourceBuilding.__index = ResourceBuilding

export type Class = typeof(setmetatable({} :: {}, ResourceBuilding)) & BaseBuilding.Class

function ResourceBuilding.new(player: Player, buildingName: string)
    local self = setmetatable(BaseBuilding.new(player, buildingName) :: any, ResourceBuilding) :: Class
    setmetatable(ResourceBuilding, BaseBuilding)

    self:Initialize()
    return self
end

function ResourceBuilding.Initialize(self: Class)
    self.Maid.UpdateRewards = task.spawn(function()
        while true do
            self:UpdateRewards()
            task.wait(1)
        end
    end)
end

function ResourceBuilding.OnUpgraded(self: Class, newUpgrade: number) end

function ResourceBuilding.IsCollecting(self: Class): boolean
    local buildingData = self:GetBuildingData()
    local fuel = buildingData and buildingData.Fuel or 0
    return fuel > 0
end

function ResourceBuilding.IsCompleted(self: Class): boolean
    local buildingData = self:GetBuildingData()
    local fuel = buildingData and buildingData.Fuel or 0
    return fuel <= 0
end

function ResourceBuilding.GetResourceEfficiency(self: Class): number
    return self.PlayerClass:GetExpeditionUpgradeModifier({ "GeneralResourceEfficiency" })
end

function ResourceBuilding.GetDurationEfficiency(self: Class): number
    return self.PlayerClass:GetExpeditionUpgradeModifier({ "GeneralDurationEfficiency" })
end

-- Return how many completed fuel has been burned
function ResourceBuilding.GetFuelBurned(self: Class): number
    local buildingData = self:GetBuildingData()
    if not buildingData then
        return
    end
    local lastRewardTime = buildingData.LastRewardTime
    if not lastRewardTime then
        return 0
    end

    local upgradeInfo = ExpeditionsInfo:GetBuildingUpgrade(self.BuildingName, buildingData.Upgrade or 1)
    if not upgradeInfo then
        return 0
    end

    local durationEfficiency = self:GetDurationEfficiency()
    local secondsPerFuel = upgradeInfo.SecondsPerFuel or 900 -- 900 seconds = 15 minutes
    secondsPerFuel *= 1 - (durationEfficiency / 100)
    local timePassed = os.time() - lastRewardTime

    -- How many complete fuel could have been burned
    local completeFuelBurned = math.floor(timePassed / secondsPerFuel)
    local currentFuel = buildingData.Fuel or 0

    -- Cant burn more fuel than have
    return math.min(completeFuelBurned, currentFuel)
end

function ResourceBuilding.AddFuel(self: Class, amount: number)
    local expeditionData = self.PlayerClass:GetExpeditionData()
    local buildingData = self:GetBuildingData()
    if not buildingData then
        return
    end

    local fuelItem = self.BuildingInfo.FuelItem
    local maxFuel = self.BuildingInfo.MaxFuel
    local currentFuel = buildingData.Fuel or 0

    if not Utils:VerifyNumber(amount, 1, maxFuel - currentFuel, true) then
        self.PlayerClass:SendWarning("You can't add that much fuel!")
        return
    end

    if not self.PlayerClass:TryRemoveItem(fuelItem, amount) then
        self.PlayerClass:SendWarning(`You do not have this amount of fuel!`)
        return
    end

    if not buildingData.LastRewardTime or currentFuel <= 0 then
        self.PlayerClass:Set({ "ExpeditionData", "Buildings", self.BuildingName, "LastRewardTime" }, os.time())
    end
    self.PlayerClass:Set({ "ExpeditionData", "Buildings", self.BuildingName, "Fuel" }, currentFuel + amount)
    self.PlayerClass:SendSuccess(`Successfully inserted fuel into {self.BuildingInfo.Name}`)
    self.PlayerClass:IncrementQuestObjective("UseExpeditionFuel", amount, {})
end

function ResourceBuilding.UpdateRewards(self: Class)
    local buildingData = self:GetBuildingData()
    local upgradeLevel = self:GetUpgradeLevel()
    if not buildingData or not upgradeLevel then
        return
    end
    local completeFuelBurned = self:GetFuelBurned(self.BuildingName, buildingData)
    if completeFuelBurned <= 0 then
        return
    end

    -- Roll new rewards and merge into existing rewards
    local upgradeInfo = ExpeditionsInfo:GetBuildingUpgrade(self.BuildingName, upgradeLevel)
    local rewardsPerFuel = upgradeInfo.RewardsPerFuel or {}
    local gainedRewards = buildingData.Rewards or {}

    local resourceEfficiency = self:GetResourceEfficiency()
    local durationEfficiency = self:GetDurationEfficiency()

    for index = 1, completeFuelBurned do
        for index, rewardEntry in rewardsPerFuel do
            local rolledEntry = self.PlayerClass:RollRewardEntry(rewardEntry)
            if rolledEntry then
                rolledEntry.Amount = math.floor(rolledEntry.Amount * (1 + (resourceEfficiency / 100)))
                table.insert(gainedRewards, rolledEntry)
            end
        end
    end

    local secondsPerFuel = upgradeInfo.SecondsPerFuel * (1 - (durationEfficiency / 100))
    local timeConsumed = completeFuelBurned * secondsPerFuel
    local newRewardTime = buildingData.LastRewardTime + timeConsumed
    local newFuel = math.max((buildingData.Fuel or 0) - completeFuelBurned, 0)
    local mergedRewards = Information:MergeRewardEntries(gainedRewards)

    self.PlayerClass:SetValues({ "ExpeditionData", "Buildings", self.BuildingName }, {
        Fuel = newFuel,
        LastRewardTime = newRewardTime,
        Rewards = mergedRewards
    })
end

function ResourceBuilding.CollectRewards(self: Class)
    local expeditionData = self.PlayerClass:GetExpeditionData()
    local buildingData = self:GetBuildingData()
    if not buildingData then
        return
    end
    local rewards = buildingData.Rewards

    if not rewards or not next(rewards) then
        self.PlayerClass:SendWarning("No rewards to claim!")
        return
    end

    local source = self:GetRewardSource()
    local receivedRewards = Nodes.GRANT_REWARDS:InvokeSelf(self.Player, rewards, nil, source)
    if not receivedRewards then
        return
    end

    self.PlayerClass:Set({ "ExpeditionData", "Buildings", self.BuildingName, "Rewards" }, {})
    self.PlayerClass:PromptObtainedRewardSlots(receivedRewards)
    table.clear(rewards)
end

return ResourceBuilding
