local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ExpeditionHUD = require(FusionPackage.Components.Expeditions.ExpeditionHUD)
}

local scope = scoped(Fusion, State, Components)
local isHUDEnabled = scope:Value(true)
local currentGamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")

scope:ScreenGui({
    Name = "ExpeditionHUD",

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if use(isHUDEnabled) and use(currentGamemode) == "Expedition" then
                return scope:ExpeditionHUD({})
            end
        end)
    }
})

Nodes.TOGGLE_EXPEDITION_HUD:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isHUDEnabled:set(enabled)
    else
        isHUDEnabled:set(not peek(isHUDEnabled))
    end
end)
