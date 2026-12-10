local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    PlayerOverhead = require(FusionPackage.Components.HUD.PlayerOverhead)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(true)
Dependencies.Information:WaitForSync()

local screenGui = scope:ScreenGui({
    Name = "PlayerOverhead",
    ClipToDeviceSafeArea = false,
    DisplayOrder = -10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:PlayerOverhead({})
        end
    end)
})
Nodes.TOGGLE_PLAYER_OVERHEAD:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isEnabled:set(enabled)
    else
        isEnabled:set(not peek(isEnabled))
    end
end)
