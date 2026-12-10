local Category = {}

Category.CategoryInfo = {
    DisplayName = "Devil's Request",
    RequiredEvent = "ShoQuestlineEvent",

    Repeatable = false,
    DataRequired = true,
    ServerControlled = true
}

Category.Quests = {
    Quest = {
        DisplayName = "Lost Photo",
        -- Description = "Clear the marked Infernal stage and defeat their boss.",
        AutoClaimOnCompletion = true,
        RemoveOnClaim = true,

        Rewards = {},

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain $Amount of $TornPhoto from $Gamemode_InfernalCult`,
                AssetType = "Item",
                Goal = 1,
                LayoutOrder = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Asset", Value = "TornPhoto" },
                    { CheckType = "AtLeast", ValueName = "Amount", Value = 16 }
                }
            },
            Exchange = {
                Type = "ShoExchangePhotos",
                Description = `Visit $Shinra at $StoryFlamingMonastery to turn in $TornPhoto`,
                Goal = 1,
                LayoutOrder = 2
            }
        }
    }
}

return Category
