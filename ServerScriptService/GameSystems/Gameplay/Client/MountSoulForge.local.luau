local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    Processor = require(FusionPackage.Components.Gamemodes.SoulFurnace.Processor),
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ForgePanel = require(FusionPackage.Components.Gamemodes.SoulFurnace.ForgePanel)
}

local GAMEMODE = "SoulFurnace"

local scope = scoped(Fusion, State, Components)
local furnace = scope:Processor()
local isEnabled = scope:Value(false)
local currentGamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
Nodes.REGISTER_MENU:InvokeSelf("SoulForge", isEnabled)

local function forge(recipeId: string)
    furnace.Purchase(recipeId)
end

scope:ScreenGui({
    Name = "SoulForge",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(isEnabled) or use(currentGamemode) ~= GAMEMODE then
            return nil
        end

        return scope:ForgePanel({
            Furnace = furnace,
            OnForge = forge,
            OnClose = function()
                Nodes.TOGGLE_MENU:FireSelf("SoulForge", false)
            end
        })
    end)
})

scope:BindAction("SoulFurnace_Forge", forge)
scope:BindAction("SoulFurnace_SetAutoForgePriority", function(recipeId: string, priority: number?)
    furnace.SetAutoForgePriority(recipeId, priority)
end)
scope:BindAction("SoulFurnace_DisableAutoForgePriority", function(recipeId: string)
    furnace.DisableAutoForgePriority(recipeId)
end)

scope:Observer(currentGamemode):onChange(function()
    isEnabled:set(false)
end)
