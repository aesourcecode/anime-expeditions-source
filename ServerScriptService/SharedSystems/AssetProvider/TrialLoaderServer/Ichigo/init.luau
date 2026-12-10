local Trial = {}

Trial.DisplayName = "Mirror of the False Moonblade"
Trial.SortOrder = 1

Trial.MapType = "Raid"
Trial.MapName = "SpiritCity"
Trial.Difficulties = { "Hard" }
Trial.Waves = require(script.Waves).Waves

return Trial
