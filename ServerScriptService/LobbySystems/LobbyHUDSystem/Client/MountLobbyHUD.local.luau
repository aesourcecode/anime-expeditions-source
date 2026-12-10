local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    RightHUD = require(FusionPackage.Components.HUD.Lobby.RightHUD)
}

local scope = scoped(Fusion, State, Components)
local isRightEnabled = scope:Value(true)

scope:ScreenGui({
    Name = "RightHUD",

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isRightEnabled) and not use(Shared.IsInAFKChamber) then
            return scope:RightHUD({})
        end
    end)
})

scope:BindAction("ToggleHotbarCurrency", function(...)
    Nodes.CLIENT_TOGGLE_HOTBAR_CURRENCY:FireServer(...)
end)

Nodes.TOGGLE_RIGHT_HUD:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isRightEnabled:set(enabled)
    else
        isRightEnabled:set(not peek(isRightEnabled))
    end
end)
