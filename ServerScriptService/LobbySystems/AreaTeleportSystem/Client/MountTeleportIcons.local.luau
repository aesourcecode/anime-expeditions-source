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
    TeleportIcons = require(FusionPackage.Components.HUD.TeleportIcons)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(true)
local isHidden = scope:Switch(Shared.ActiveMenu)(Shared.FullscreenMenus)

local screenGui = scope:ScreenGui({
    Name = "TeleportIcons",
    ClipToDeviceSafeArea = false,
    DisplayOrder = -20,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) and not use(isHidden) then
            return scope:TeleportIcons({})
        end
    end)
})
Nodes.TOGGLE_TELEPORT_ICONS:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isEnabled:set(enabled)
    else
        isEnabled:set(not peek(isEnabled))
    end
end)
