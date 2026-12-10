local Trial = {}

Trial.MapType = "Story"
Trial.MapName = "WestCity"
Trial.Difficulties = { "Hard" }
Trial.Waves = require(script.Waves).Waves
Trial.Update = 1

Trial.AutoClaimQuests = {
    { "Map_WestCity", "Cell1" }
}

return Trial
