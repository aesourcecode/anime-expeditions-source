local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Repeat-entry items shown alongside the map's normal act progression.
return {
    CrumblingFragment = require(ReplicatedStorage.Assets.Items.CrumblingFragment).QueueData
}
