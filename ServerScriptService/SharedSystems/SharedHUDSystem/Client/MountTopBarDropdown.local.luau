local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local TutorialHUD =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("TutorialHUD"))
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    TopBar = require(FusionPackage.Components.HUD.TopBar),
    TopBarDropdownButton = require(FusionPackage.Components.HUD.TopBar.DropdownButton),
    TutorialStep = require(FusionPackage.Components.Processors.TutorialStep)
}
local scope = scoped(Fusion, State, Components)
local actions = scope:Value({ "JoinFriend", "ToggleCodes" })

local actionCallbacks = {
    ToggleCodes = function()
        Actions.ToggleMenu("Codes")
    end,
    JoinFriend = function()
        Actions.ToggleMenu("JoinFriend")
    end,
    ToggleLobbyMusic = function()
        Actions.ToggleMenu("LobbyMusic")
    end
}

local tutorialStep = scope:TutorialStep()
scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        if not TutorialHUD.IsRevealed(use(tutorialStep), "TopBarDropdown") then
            return
        end

        table.insert(
            scope,
            Actions.AddTopBarButton(
                "Left",
                scope:TopBarDropdownButton({
                    Icon = "circle-three-dots-horizontal",
                    Actions = actions,
                    LayoutOrder = -100,

                    OnActionActivated = function(action: string)
                        actionCallbacks[action]()
                    end
                })
            )
        )
    end))
    :onChange(function() end)

Nodes.TOP_BAR_ADD_DROPDOWN_ACTION:Connect(function(action: string, callback: (() -> ())?)
    local currentActions = peek(actions)
    if not table.find(currentActions, action) then
        table.insert(currentActions, action)
        table.sort(currentActions)
        actions:set(currentActions)

        if callback then
            actionCallbacks[action] = callback
        end
    end
end)

Nodes.TOP_BAR_REMOVE_DROPDOWN_ACTION:Connect(function(action: string)
    local currentActions = peek(actions)
    local index = table.find(currentActions, action)
    if index then
        table.remove(currentActions, index)
        actions:set(currentActions)
    end
end)
