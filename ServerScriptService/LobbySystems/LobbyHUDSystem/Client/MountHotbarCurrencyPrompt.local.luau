local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    HotbarCurrencySelectionPrompt = require(FusionPackage.Components.Prompts.HotbarCurrencySelection)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("HotbarCurrencySelection", isEnabled)

local promptScope

scope:Observer(isEnabled):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isEnabled) then
        promptScope = scope:HotbarCurrencySelectionPrompt({})

        table.insert(promptScope, function()
            promptScope = nil
            isEnabled:set(false)
        end)
    end
end)
