local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Battlepass = require(FusionPackage.Components.Menu.Battlepass)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("Battlepass", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Battlepass",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Battlepass({})
        end
    end)
})

scope:BindAction("ClaimBattlepassReward", function(dataKey: string, rewardIndex: number, rewardTier: string)
    Nodes.CLAIM_BATTLEPASS_REWARD:FireServer(dataKey, rewardIndex, rewardTier)
end)
scope:BindAction("ClaimAllBattlepassRewards", function(dataKey: string)
    Nodes.CLAIM_ALL_BATTLEPASS_REWARDS:FireServer(dataKey)
end)
