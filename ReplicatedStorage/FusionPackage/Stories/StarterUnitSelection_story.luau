local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    StarterUnitSelectionPrompt = require(Package.Components.Prompts.StarterUnitSelection)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
            if gameProcessedEvent then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                Actions.HandleInput("ClickInstance", true)
            end
        end)
    )
    table.insert(
        scope,
        UserInputService.InputEnded:Connect(function(input: InputObject, gameProcessedEvent: boolean)
            if gameProcessedEvent then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                Actions.HandleInput("ClickInstance", false)
            end
        end)
    )

    scope:StarterUnitSelectionPrompt({
        Units = { "Luffy", "Sasuke", "Goku" },
        OnSelect = function(...)
            warn(...)
        end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
