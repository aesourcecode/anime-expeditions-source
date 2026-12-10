local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local LiveData = require(Package.Components.Menu.SessionRewards.LiveData)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    SessionRewards = require(Package.Components.Menu.SessionRewards)
}

local scope = Fusion.scoped(Fusion, State, Components)
local isEnabled = scope:GetState("SessionRewardsEnabled", false)
Nodes.REGISTER_MENU:InvokeSelf("SessionRewards", isEnabled)

scope:ScreenGui({
    Name = "SessionRewards",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 11,

    [Children] = scope:Computed(function(use, menuScope: typeof(scope))
        if not use(isEnabled) or not use(Shared.IsInGame) then
            return nil
        end

        return menuScope:SessionRewards({
            Data = LiveData(menuScope),
            OnClose = function()
                Actions.ToggleMenu("SessionRewards")
            end
        })
    end)
})

scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        isEnabled:set(false)
    end
end)
