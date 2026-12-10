local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ShinyTransfer = require(FusionPackage.Components.Menu.ShinyTransfer)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("ShinyTransfer", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "ShinyTransfer",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:ShinyTransfer({})
        end
    end)
})

scope:BindAction("TransferShinyUnit", function(shinyUnitId: string, normalUnitId: string)
    local requestSignal = Nodes.UNIT_SHINY_TRANSFER:Request(shinyUnitId, normalUnitId)
    requestSignal:Timeout(2)
    return requestSignal:Wait()
end)
