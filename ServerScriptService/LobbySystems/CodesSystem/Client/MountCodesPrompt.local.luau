local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    CodesPrompt = require(FusionPackage.Components.Prompts.Codes)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("Codes", isEnabled)

local promptScope

scope:Observer(isEnabled):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isEnabled) then
        promptScope = scope:CodesPrompt({})

        table.insert(promptScope, function()
            promptScope = nil
            isEnabled:set(false)
        end)
    end
end)

scope:BindAction("RedeemCode", function(...)
    local requestSignal = Nodes.CLAIM_CODE:Request(...)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
