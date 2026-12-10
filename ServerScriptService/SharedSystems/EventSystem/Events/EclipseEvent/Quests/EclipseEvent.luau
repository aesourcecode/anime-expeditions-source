local Category = {}

Category.CategoryInfo = {
    DisplayName = "Falcon's Eclipse",
    RequiredEvent = "EclipseEvent",

    Repeatable = false,
    DataRequired = true,
    ServerControlled = true
}

Category.Quests = {
    Quest = {
        DisplayName = `Redemption or Sacrifice`,
        -- Description =
        -- `Obtain $GriffithEVOSilver or $GriffithFemtoEVO from an eclipse stage. Seek what is beyond the eclipse - redemption, or sacrifice.`, --
        -- Yes this is wrote by me, i am genius
        AutoClaimOnCompletion = true,
        RemoveOnClaim = true,

        Rewards = {},

        Objectives = {
            OwnSouls = {
                Type = "OwnAsset",
                Description = `Obtain $Amount of either $RedemptionGriffithShard or $SacrificeGriffithShard from $Gamemode_EclipseEvent`,
                AssetType = "Item",
                Goal = 1,
                LayoutOrder = 1,

                Conditions = {
                    {
                        CheckType = "AnyOf",
                        ValueName = "Asset",
                        Value = { "RedemptionGriffithShard", "SacrificeGriffithShard" }
                    },
                    { CheckType = "AtLeast", ValueName = "Amount", Value = 150 }
                }
            },
            ExchangeSouls = {
                Type = "GriffithExchangeSouls",
                Description = `Visit $Griffith at $StoryRedLake to exchange $RedemptionGriffithShard into $GriffithSilverEVOItem, or $SacrificeGriffithShard into $GriffithFemtoEVOItem`,
                Goal = 1,
                LayoutOrder = 2
            }
        }
    }
}

return Category
