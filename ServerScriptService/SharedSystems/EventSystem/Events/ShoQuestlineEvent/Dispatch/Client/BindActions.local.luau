local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {
    ShoPhotoFramePrompt = require(FusionPackage.Components.Prompts.ShoPhotoFrame)
}
local scope = scoped(Fusion, State, Components)
local promptScope: typeof(scope)?

local function cleanup()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end
end

scope:BindAction("ShoQuestlineEvent_ViewPhoto", function()
    cleanup()
    promptScope = scope:ShoPhotoFramePrompt({})
end)

-- Close prompt if any menu is toggled
Nodes.TOGGLE_MENU:Connect(cleanup)
