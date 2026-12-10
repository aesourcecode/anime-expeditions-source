local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)

-- Boss definitions live in FourthGateRules so the client can show them too.
return {
    Reward = Rules.RewardItem,
    Bosses = Rules.Bosses
}
