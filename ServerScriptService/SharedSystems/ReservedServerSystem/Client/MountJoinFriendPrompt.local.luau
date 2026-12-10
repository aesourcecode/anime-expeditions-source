local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    JoinFriendPrompt = require(FusionPackage.Components.Prompts.JoinFriend)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("JoinFriend", isEnabled)

local promptScope

scope:Observer(isEnabled):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isEnabled) then
        promptScope = scope:JoinFriendPrompt({})

        table.insert(promptScope, function()
            promptScope = nil
            isEnabled:set(false)
        end)
    end
end)

scope:BindAction("JoinFriend", function(...)
    local requestSignal = Nodes.REQUEST_JOIN_FRIEND:Request(...)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
