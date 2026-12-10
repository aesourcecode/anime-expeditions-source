local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)

local BaseBuilding = require(script.Parent.BaseBuilding)

local TrainingGrounds = {}
TrainingGrounds.__index = TrainingGrounds

export type Class = BaseBuilding.Class & {}

function TrainingGrounds.new(player: Player)
    local self = setmetatable(BaseBuilding.new(player, script.Name) :: any, TrainingGrounds) :: Class
    setmetatable(TrainingGrounds, BaseBuilding)

    self:Initialize()
    return self
end

function TrainingGrounds.Initialize(self: Class) end

function TrainingGrounds.OnUpgraded(self: Class, newUpgrade: number) end

--[[
    Player can enter a unit into the training grounds for any interval of 15 minutes they desire,
    capped at 24 hours. While in the training grounds units gain XP passively,
    player can remove unit from the grounds at any point
]]
function TrainingGrounds.PutUnitIntoTraining(self: Class, unitId: Types.UnitID)
    if self.PlayerClass:IsUnitInTrainingGrounds(unitId) then
        self.PlayerClass:SendWarning(`This unit is already in training!`)
        return
    end

    self.PlayerClass:SendSuccess(`Successfully put unit into training grounds`)
    self.PlayerClass:AddUnitTrainingGrounds(unitId)
    self.PlayerClass:IncrementQuestObjective("AddUnitToTrainingGrounds", 1, {})
end

function TrainingGrounds.RemoveUnitFromTraining(self: Class, unitId: Types.UnitID)
    if
        not unitId
        or not self.PlayerClass:GetUnitData(unitId)
        or not self.PlayerClass:IsUnitInTrainingGrounds(unitId)
    then
        return
    end

    self.PlayerClass:SendSuccess(`Removed unit from training grounds`)
    self.PlayerClass:RemoveUnitTrainingGrounds(unitId)
end

return TrainingGrounds
