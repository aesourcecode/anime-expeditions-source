local Category = {}

Category.CategoryInfo = {
    DisplayName = "Lost Shipment",
    RequiredEvent = script.Name,
    HideFromMenu = true,

    Repeatable = false,
    DataRequired = true,
    ServerControlled = true
}

Category.Quests = {}

Category.Quests.LostShipment = {
    DisplayName = `Lost Shipment`,
    Description = `Bring one of my lost crates back to me!`,
    LayoutOrder = 1,
    RemoveOnClaim = true,
    AutoClaimOnCompletion = true,

    Rewards = {
        { Asset = "LostShipmentReward", Amount = 1 }
    },

    Objectives = {
        ReturnCrate = {
            Type = "ReturnCrate",
            Description = `Find & return $Trunks's crate`,
            Goal = 1
        }
    }
}

return Category
