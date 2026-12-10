local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = ReplicatedStorage.Shared.Information.Maps
local HuecoMundoAct1 = require(Maps.Story.HuecoMundo["Act 1"])

local Trial = {}

Trial.Update = 4
Trial.ParentTrialUnit = "Ichigo"
Trial.DisplayName = "Resurrection of the False Moonblade"
Trial.SortOrder = 2
Trial.Gamemode = "IchigoResurrection"
Trial.MapType = "Story"
Trial.MapName = "HuecoMundo"
Trial.Difficulties = { "Hard" }
Trial.Waves = HuecoMundoAct1.Waves

return Trial
