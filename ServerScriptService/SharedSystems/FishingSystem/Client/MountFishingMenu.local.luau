local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage.Colors)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    FishingMenu = require(FusionPackage.Components.Fishing.FishingMenu),
    YieldScreenTransition = require(FusionPackage.Components.HUD.ScreenTransition.Yield)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewParameters = scope:Value({})

local function screenTransition(enabled: boolean)
    scope:YieldScreenTransition({
        Gradient = Colors.Gradients.Fishing
    })
end
Nodes.REGISTER_MENU:InvokeSelf("Fishing", isEnabled, screenTransition)

scope:ScreenGui({
    Name = "Fishing",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if not use(isEnabled) then
                return
            end

            table.insert(scope, function()
                viewParameters:set({})
            end)
            return scope:FishingMenu({
                Page = scope:KeyOf(viewParameters, "Page"),

                OnClose = function()
                    Actions.ToggleMenu("Fishing", false)
                end
            })
        end)
    }
})

local function openPage(page: string?)
    viewParameters:set({ Page = page })
    Nodes.TOGGLE_MENU:FireSelf("Fishing", true)
end

scope:BindAction("OpenFishingPage", openPage)
