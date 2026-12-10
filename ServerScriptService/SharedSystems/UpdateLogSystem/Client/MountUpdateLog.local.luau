local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Keys = require(FusionPackage.Keys)
local State = require(FusionPackage.State)
local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local peek = Fusion.peek

Information:WaitForSync()

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    UpdateLogPrompt = require(FusionPackage.Components.Menu.UpdateLog.Prompt),
    TopButton = require(FusionPackage.Components.HUD.TopBar.Button),
    TutorialStep = require(FusionPackage.Components.Processors.TutorialStep)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local displaySize = scope:DisplaySize()
local isSmallDisplay = scope:IsEqual(displaySize, Enum.DisplaySize.Small)
local tutorialStep = scope:TutorialStep()
local promptScope
Nodes.REGISTER_MENU:InvokeSelf("UpdateLog", isEnabled)

-- Mount Prompt
scope:Observer(isEnabled):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isEnabled) then
        promptScope = scope:UpdateLogPrompt({})

        table.insert(promptScope, function()
            promptScope = nil
            isEnabled:set(false)
        end)
    end
end)

-- Add TopBar button/dropdown
scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        if not TutorialHUD.IsRevealed(use(tutorialStep), "UpdateLog") then
            return
        end

        if use(isSmallDisplay) then
            table.insert(
                scope,
                Actions.AddTopBarDropdownAction("ToggleUpdateLog", function()
                    Actions.ToggleMenu("UpdateLog")
                end)
            )
        else
            table.insert(
                scope,
                Actions.AddTopBarButton(
                    "Right",
                    scope:TopButton({
                        Icon = "megaphone",
                        Text = scope:Output(string.format, "UPD %g", Information.Update),
                        LayoutOrder = 10,
                        Selected = isEnabled,

                        [Keys.Tooltip] = "Update Log",
                        [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                        [OnEvent("Activated")] = function()
                            Actions.ToggleMenu("UpdateLog")
                        end
                    })
                )
            )
        end
    end))
    :onChange(function() end)

-- Nodes
Nodes.TOGGLE_MENU:Connect(function(menuName: string)
    if menuName == "UpdateLog" then
        return
    end

    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end
end)
Nodes.PROMPT_UPDATE_LOG:Connect(function()
    Information:WaitForSync()

    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    promptScope = scope:UpdateLogPrompt({})
end)

Nodes.UPDATE_LOG_READY:FireServer()
