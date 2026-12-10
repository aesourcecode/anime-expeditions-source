-- Rarity-specific defaults stay out of the shared indicator renderers.
return {
    Exalted = {
        DefaultAOEColor = "AOEColorCrimson",
        Zones = {
            -- Matches the game's existing Colors.Red.
            ["Demons Presence"] = Color3.fromRGB(255, 65, 65)
        }
    }
}
