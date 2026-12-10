local Trial = {}

Trial.Update = 4
Trial.ParentTrialUnit = "Kenpachi"
Trial.DisplayName = "The Blade That Would Not Break"
Trial.SortOrder = 2
Trial.MapType = "Raid"
Trial.MapName = "SpiritCity"
Trial.Difficulties = { "Hard" }
-- Reuse the existing Spirit City trial curve until a dedicated sheet row exists.
Trial.ScalingTrialUnit = "Ichigo"
Trial.Waves = require(script.Waves).Waves

return Trial
