local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ProximityPrompt = require(FusionPackage.Components.HUD.ProximityPrompt)
}

local scope = scoped(Fusion, State, Components)

local proximityPrompts = scope:ScreenGui({
    Name = "ProximityPrompt",
    ClipToDeviceSafeArea = false,
    DisplayOrder = -9
})

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
    prompt.Style = Enum.ProximityPromptStyle.Custom
    prompt.KeyboardKeyCode = (Enum.KeyCode :: any).World95
    prompt.GamepadKeyCode = (Enum.KeyCode :: any).World95

    local scope = innerScope(scope, Fusion, State, Components)
    local promptGui = scope:ProximityPrompt({
        ProximityPrompt = prompt,
        Gradient = scope:AttributeOf(prompt, "Gradient"),
        Parent = proximityPrompts
    })

    scope:BindInput("InteractPrompt", function(isPressed: boolean)
        if not proximityPrompts.Enabled or not Nodes.IS_INPUT_ENABLED:InvokeSelf("InteractPrompt") then
            return
        end

        if isPressed then
            prompt:InputHoldBegin()
        else
            prompt:InputHoldEnd()
        end
    end)

    table.insert(
        scope,
        proximityPrompts:GetPropertyChangedSignal("Enabled"):Connect(function(isEnabled: boolean)
            if not isEnabled then
                prompt:InputHoldEnd()
            end
        end)
    )

    prompt.PromptHidden:Once(function()
        scope:doCleanup()
    end)
end)

Nodes.TOGGLE_PROXIMITY_PROMPTS:Connect(function(isEnabled: boolean?)
    if isEnabled ~= nil then
        proximityPrompts.Enabled = isEnabled
    else
        proximityPrompts.Enabled = not proximityPrompts.Enabled
    end
end)
