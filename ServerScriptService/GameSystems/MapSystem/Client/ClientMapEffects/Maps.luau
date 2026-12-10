return {

    ["FlowerForest"] = {
        Effects = {
            ["ButterflyFoliage"] = {},
            ["DebrisUnderUnit"] = { DebrisName = "DirtPlacement" },
            ["InteractiveFoliage"] = {}
        }
    },

    ["SpiritCity"] = {
        Effects = {
            ["LensFlare"] = {}
        }
    },

    ["KaijuEvent"] = {
        ReloadOnMapChange = true,
        Effects = {
            ["KaijuLightingZones"] = {
                ZoneFolder = "LightingZones",
                DefaultLighting = "LightingConfig",
                LightingByZone = {
                    ZoneCity = "CityLightingConfig",
                    ZoneVillage = "LightingConfig"
                }
            }
        }
    }
}
