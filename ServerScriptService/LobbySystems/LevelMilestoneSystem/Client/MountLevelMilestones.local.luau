local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    LevelMilestones = require(FusionPackage.Components.Menu.LevelMilestones)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("LevelMilestones", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "LevelMilestones",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            table.insert(scope, Nodes.HIDE_HUD:InvokeSelf())
            return scope:LevelMilestones({})
        end
    end)
})

scope:BindAction("ClaimLevelMilestone", function(level: number)
    Nodes.CLAIM_LEVEL_MILESTONE:FireServer(level)
end)
