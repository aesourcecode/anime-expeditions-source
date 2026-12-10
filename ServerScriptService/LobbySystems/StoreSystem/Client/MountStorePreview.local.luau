local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = ReplicatedStorage.FusionPackage
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage.Nodes)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    LiveStore = require(Package.Components.Menu.Store.Wireframes.LiveStore)
}

local scope = Fusion.scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local screenGuiState = scope:Value()
local paused = scope:IsEqual(scope:PropertyOf(screenGuiState, "Enabled"), false)

-- This opt-in route leaves the existing Shop registration and HUD entry intact.
Nodes.REGISTER_MENU:InvokeSelf("StorePreview", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "StorePreview",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(isEnabled) then
            return
        end

        Actions.SetMusic("Music", "StoreMusic")
        table.insert(scope, Actions.ResetMusic)

        return scope:LiveStore({
            Compact = use(Shared.IsSmallDisplay),
            Paused = paused,
            OnPurchase = Actions.StorePurchaseProduct,
            OnGift = Actions.StoreGiftProduct,
            OnPreview = Actions.StorePreviewProduct,
            OnClose = function()
                Actions.ToggleMenu("StorePreview", false)
            end,
            OnEventShop = function()
                Actions.ToggleMenu("Shops", true)
            end
        })
    end)
})
screenGuiState:set(screenGui)

scope:Hydrate(screenGui) {
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}

script.Destroying:Connect(function()
    scope:doCleanup()
end)
