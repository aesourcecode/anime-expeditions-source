local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

if not Information:HasWikiTool(Players.LocalPlayer) then
    return
end

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    WikiTools = require(FusionPackage.Components.Menu.WikiTools)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("WikiTools", isEnabled)

scope:ScreenGui({
    Name = "WikiTools",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:WikiTools({
                OnClose = function()
                    Actions.ToggleMenu("WikiTools", false)
                end
            })
        end
    end)
})

Actions.AddTopBarDropdownAction("ToggleWikiTools", function()
    Actions.ToggleMenu("WikiTools")
end)
