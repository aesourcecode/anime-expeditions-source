local Category = {}

Category.CategoryInfo = {
    DisplayName = "Wandering Trader",
    RequiredEvent = "WanderingTrader",
    HideFromMenu = true,
    DataRequired = true
}

-- 5.0: the trader is permanent, so the old buy-5/10/15 EventCoin quests were removed. The
-- category stays (empty) so old QuestData.WanderingTrader still resolves; the trader
-- event clears it.
Category.Quests = {}

return Category
