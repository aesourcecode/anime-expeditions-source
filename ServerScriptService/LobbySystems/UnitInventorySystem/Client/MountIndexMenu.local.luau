local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Index = require(FusionPackage.Components.Menu.Index)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("Index", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Index",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Index({})
        end
    end)
})

scope:BindAction("IndexClaimReward", function(...)
    Nodes.INDEX_CLAIM:FireServer(...)
end)
scope:BindAction("IndexClaimAllRewards", function(...)
    Nodes.INDEX_CLAIM_ALL:FireServer(...)
end)
