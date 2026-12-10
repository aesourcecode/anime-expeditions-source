local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Keys = require(FusionPackage.Keys)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local TutorialHUD =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("TutorialHUD"))
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    TopBar = require(FusionPackage.Components.HUD.TopBar),
    TopBarDropdownButton = require(FusionPackage.Components.HUD.TopBar.DropdownButton),
    TopButton = require(FusionPackage.Components.HUD.TopBar.Button),
    TutorialStep = require(FusionPackage.Components.Processors.TutorialStep)
}
local scope = scoped(Fusion, State, Components)
local isEnabled = scope:GetState("TopBarEnabled", true)
local tutorialStep = scope:TutorialStep()

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Captures, false)
scope:ScreenGui({
    Name = "TopBar",
    ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
    DisplayOrder = 9999,

    [Children] = {
        scope:TopBar({
            Visible = isEnabled
        }),
        GameReturnLobby = scope:Computed(function(use, scope: typeof(scope))
            if not use(Shared.IsInGame) or use(Shared.GameStates.Gamemode) == "Lobby" then
                return
            end
            if not TutorialHUD.IsRevealed(use(tutorialStep), "BackToLobby") then
                return
            end

            table.insert(
                scope,
                Actions.AddTopBarButton(
                    "Left",
                    scope:TopButton({
                        Icon = "door-open-arrow-to-bottom-right",
                        LayoutOrder = 9,

                        [Keys.Tooltip] = "Back to Lobby",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                        [OnEvent("Activated")] = Actions.GameReturnLobby
                    })
                )
            )
        end)
    }
})
scope:BindAction("ToggleTopBar", function(enabled: boolean)
    isEnabled:set(enabled)
end)

Nodes.TOP_BAR_ADD_BUTTON:Connect(function(...)
    Actions._AddTopBarButton(...)
end)
Nodes.TOGGLE_TOP_BAR:Connect(function(enabled: boolean?)
    if enabled ~= nil then
        isEnabled:set(enabled)
    else
        isEnabled:set(not peek(isEnabled))
    end
end)
