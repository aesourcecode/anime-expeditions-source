local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))
local peek = Fusion.peek

local Navigations = {}

local function startUINavigation(navigationType: string, ...)
    Shared.UINavigation:set(navigationType)
    Actions[`Navigation_{navigationType}`](...)
end

local function endUINavigation(navigationType: string)
    if peek(Shared.UINavigation) == navigationType then
        Shared.UINavigation:set(nil)
    end
end

Shared.Scope:BindAction("StartUINavigation", startUINavigation)
Shared.Scope:BindAction("EndUINavigation", endUINavigation)
Nodes.END_UI_NAVIGATION:Connect(endUINavigation)
