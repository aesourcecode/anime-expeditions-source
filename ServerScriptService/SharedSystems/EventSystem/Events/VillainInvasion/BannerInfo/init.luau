return {
    Currency = "VillainCurrency",
    Cost = 50,
    LayoutOrder = 5,

    Discount = false,
    LuckBoostAllowed = false,
    ShinyBoostAllowed = true,

    AssetTypes = { "Unit", "Skin" },

    Offset = 3,
    Event = true,

    Skins = {
        "SenkuVillain",
        "UtahimeVillain",
        "DoflamingoVillain",
        "GabimaruVillain",
        "GowtherVillain"
    },

    Rates = {
        Rare = { Chance = 74.68 },
        Epic = { Chance = 15.06 },
        Legendary = { Chance = 10 },
        Mythic = { Chance = 0.25 },
        Secret = { Chance = 0.01 }
    },

    Pity = {
        Legendary = 50,
        Mythic = 400,
        Secret = 10000
    },

    Filter = function(assetName: string, assetInfo: {})
        local skinRarities = { "Rare", "Epic", "Legendary" }
        local allowedSkins = {
            "SenkuVillain",
            "UtahimeVillain",
            "DoflamingoVillain",
            "GabimaruVillain",
            "GowtherVillain"
        }

        if assetInfo.Type == "Skin" then
            return table.find(allowedSkins, assetName) ~= nil
        end
        if table.find(skinRarities, assetInfo.Rarity) then
            return false
        end
        local summonable = assetInfo.Summonable or {}
        return table.find(summonable, "VillainInvasion") ~= nil
    end,

    -- Replaces default gems
    CurrencyProducts = {
        "VillainCurrency1",
        "VillainCurrency2",
        "VillainCurrency3",
        "VillainCurrency4"
    },

    Styling = require(script.Styling)
}
