local RoleRewards = {}

-- Any roles' rewards outside of this list will be lost if the player loses the
-- corresponding role.
RoleRewards.UnstrictRewards = {
    ["Early Access"] = true,
    ["Early Access+"] = true
}

RoleRewards.Rewards = {
    ["Early Access"] = {
        { Asset = "EarlyAccessTitle" }
    },
    ["Early Access+"] = {
        { Asset = "EarlyAccessPlusTitle" },
        { Asset = "EaPlusHatAccessory" },
        { Asset = "SwingArmsEmote" }
    },
    ["Developer"] = {
        { Asset = "DeveloperTitle" }
    },
    ["Planner"] = {
        { Asset = "PlannerTitle" }
    },
    ["Bug Hunter"] = {
        { Asset = "BugHunterTitle" }
    },
    ["Tester"] = {
        { Asset = "TesterTitle" }
    },
    ["Moderator"] = {
        { Asset = "ModeratorTitle" }
    },
    ["Manager"] = {
        { Asset = "GameManagerTitle" }
    },
    ["Wiki Staff"] = {
        { Asset = "WikiTitle" }
    },
    ["Staff"] = {
        { Asset = "StaffTitle" }
    },
    ["Content Creator"] = {
        { Asset = "ContentCreatorTitle" }
    }
}

return RoleRewards
