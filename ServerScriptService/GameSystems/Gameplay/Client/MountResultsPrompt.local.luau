local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    GameResultsPrompt = require(FusionPackage.Components.Prompts.GameResults)
}

local scope = scoped(Fusion, State, Components)
local resultData = scope:KeyOf(Dependencies.SessionData, "GameResults")
local isEnabled = scope:IsValid(resultData, "table")
local isShown = scope:Value(false)
local isVisible = scope:And(isEnabled, isShown)
local promptScope

Nodes.REGISTER_MENU:InvokeSelf("GameResults", isShown)

scope:Observer(isVisible):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isVisible) then
        promptScope = scope:GameResultsPrompt({
            ResultData = resultData,

            OnClose = function()
                isShown:set(false)
            end
        })

        table.insert(promptScope, function()
            promptScope = nil
            isShown:set(false)
        end)
    end
end)

scope:BindAction("ToggleEndScreen", function()
    Nodes.TOGGLE_MENU:FireSelf("GameResults", true)
end)

Nodes.SHOW_END_SCREEN:Connect(function()
    local data = peek(resultData)
    if data then
        if data.Collapsed ~= true then
            Nodes.TOGGLE_MENU:FireSelf("GameResults", true)
        end
    else
        local cleanup
        cleanup = scope:Observer(resultData):onChange(function()
            local data = peek(resultData)
            if not data then
                return
            end

            cleanup()
            if data.Collapsed ~= true then
                Nodes.TOGGLE_MENU:FireSelf("GameResults", true)
            end
        end)
    end
end)

scope:Observer(resultData):onChange(function()
    if not peek(resultData) then
        Nodes.TOGGLE_MENU:FireSelf("GameResults", false)
    end
end)

scope:Observer(Shared.IsGameActive):onChange(function()
    if not peek(Shared.IsGameActive) then
        return
    end

    Nodes.TOGGLE_MENU:FireSelf("GameResults", false)
end)
